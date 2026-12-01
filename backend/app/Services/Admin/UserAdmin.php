<?php

namespace App\Services\Admin;

use App\Exceptions\AdminActionException;
use App\Models\CheckIn;
use App\Models\DeviceToken;
use App\Models\PointTransaction;
use App\Models\Review;
use App\Models\User;
use App\Models\UserBadge;
use App\Services\Leaderboard\LeaderboardService;
use App\Services\Users\AccountDeleter;
use Illuminate\Support\Arr;
use Illuminate\Support\Facades\DB;

/**
 * What an admin can do to a user from the admin panel. Every action ends up in the admin log.
 *
 * Admin accounts are never blocked or deleted from here: that is done on purpose, in the
 * database, so one wrong click cannot lock everybody out.
 */
class UserAdmin
{
    /** The only fields an admin can change on a user. */
    private const EDITABLE = ['name', 'username', 'email'];

    public function __construct(
        private readonly AdminLogger $log,
        private readonly AccountDeleter $accounts,
        private readonly LeaderboardService $leaderboard,
    ) {
        //
    }

    /**
     * Changes name, username and/or email. Anything else in $data is ignored.
     *
     * @param  array<string, mixed>  $data
     */
    public function update(User $user, array $data): User
    {
        $user->fill(Arr::only($data, self::EDITABLE));

        $changes = [];

        foreach ($user->getDirty() as $field => $to) {
            $changes[$field] = ['from' => $user->getOriginal($field), 'to' => $to];
        }

        if ($changes === []) {
            return $user;
        }

        $user->save();

        if (array_key_exists('username', $changes)) {
            // The board shows usernames.
            $this->leaderboard->forget();
        }

        $this->log->record('user.updated', 'user', $user->id, $user->username, $changes);

        return $user;
    }

    /** Signs the user out everywhere and keeps them out. Their data stays. */
    public function block(User $user): void
    {
        $this->assertManageable($user);

        if (! $user->is_active) {
            return;
        }

        DB::transaction(function () use ($user) {
            $user->forceFill(['is_active' => false])->save();
            $user->tokens()->delete();
            DeviceToken::query()->where('user_id', $user->id)->delete();
        });

        $this->leaderboard->forget();
        $this->log->record('user.blocked', 'user', $user->id, $user->username);
    }

    public function unblock(User $user): void
    {
        $this->assertManageable($user);

        if ($user->is_active) {
            return;
        }

        $user->forceFill(['is_active' => true])->save();

        $this->leaderboard->forget();
        $this->log->record('user.unblocked', 'user', $user->id, $user->username);
    }

    /** Deletes the account with everything in it, the same way the user can in the app. */
    public function delete(User $user): void
    {
        $this->assertManageable($user);

        $id = $user->id;
        $label = $user->username;
        $summary = [
            'email' => $user->email,
            'points' => $user->total_points,
            'check_ins' => $user->total_checkins,
            'reviews' => Review::withTrashed()->where('user_id', $id)->count(),
        ];

        $this->accounts->delete($user);

        $this->log->record('user.deleted', 'user', $id, $label, $summary);
    }

    /**
     * Removes a (fake) check-in and takes its points back.
     *
     * The check-in row is deleted, a negative line goes into the points ledger, and the
     * user's totals are lowered by the same amount. "Reached this score at" moves back to
     * the user's latest remaining check-in, so the leaderboard tie-break stays honest.
     * The day is free again, so the user can check in at that cafe once more. Badges are
     * not taken back automatically (see `revokeBadge`).
     */
    public function removeCheckIn(CheckIn $checkIn): void
    {
        $userId = (int) $checkIn->user_id;
        $points = (int) $checkIn->points_awarded;
        $cafeName = $checkIn->cafe?->name;
        $date = $checkIn->check_in_date?->toDateString();
        $username = User::query()->whereKey($userId)->value('username');

        $totalAfter = DB::transaction(function () use ($checkIn, $userId, $points): ?int {
            // Lock the user, so this cannot clash with a check-in made at the same moment.
            DB::table('users')->where('id', $userId)->lockForUpdate()->value('id');

            if (CheckIn::query()->whereKey($checkIn->getKey())->delete() === 0) {
                return null; // Somebody removed it a moment ago.
            }

            if ($points > 0) {
                PointTransaction::create([
                    'user_id' => $userId,
                    'points' => -$points,
                    'reason' => 'admin_removal',
                    'reference_type' => CheckIn::class,
                    'reference_id' => $checkIn->getKey(),
                ]);
            }

            DB::table('users')->where('id', $userId)->update([
                'total_points' => DB::raw("GREATEST(total_points - {$points}, 0)"),
                'total_checkins' => DB::raw('GREATEST(total_checkins - 1, 0)'),
                'points_reached_at' => CheckIn::query()->where('user_id', $userId)->max('checked_in_at'),
            ]);

            return (int) DB::table('users')->where('id', $userId)->value('total_points');
        });

        if ($totalAfter === null) {
            return;
        }

        $this->leaderboard->forget();

        $this->log->record('checkin.removed', 'user', $userId, $username, [
            'cafe' => $cafeName,
            'date' => $date,
            'points_removed' => $points,
            'points_now' => $totalAfter,
        ]);
    }

    /**
     * Takes a badge away. If the user still qualifies, they get it again at their next
     * check-in or review, so this is for badges that were earned with fake activity.
     */
    public function revokeBadge(UserBadge $userBadge): void
    {
        $userBadge->loadMissing('badge');

        $userId = (int) $userBadge->user_id;
        $name = $userBadge->badge?->name ?? 'Badge #'.$userBadge->badge_id;

        if (UserBadge::query()->whereKey($userBadge->getKey())->delete() === 0) {
            return;
        }

        $username = User::query()->whereKey($userId)->value('username');

        $this->log->record('badge.revoked', 'user', $userId, $username, ['badge' => $name]);
    }

    private function assertManageable(User $user): void
    {
        if ($user->isAdmin()) {
            throw new AdminActionException(
                'Admin accounts cannot be blocked or deleted from the panel. Change the role in the database first.'
            );
        }
    }
}
