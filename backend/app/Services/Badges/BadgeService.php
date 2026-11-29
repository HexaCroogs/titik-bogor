<?php

namespace App\Services\Badges;

use App\Models\Badge;
use App\Models\User;
use App\Models\UserBadge;
use App\Services\Leaderboard\LeaderboardService;
use App\Services\Notifications\NotificationService;
use Carbon\CarbonInterface;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Support\Collection;

class BadgeService
{
    public function __construct(
        private readonly LeaderboardService $leaderboard,
        private readonly NotificationService $notifications,
    ) {
        //
    }

    /**
     * Awards every active badge the user has now earned and does not have yet,
     * and puts each one in their inbox. Returns only the new ones.
     *
     * @return Collection<int, Badge>
     */
    public function evaluate(User $user): Collection
    {
        $owned = UserBadge::where('user_id', $user->id)->pluck('badge_id');
        $metrics = new BadgeMetrics($user, $this->leaderboard);
        $awarded = new Collection;

        foreach (Badge::active()->orderBy('sort_order')->orderBy('id')->get() as $badge) {
            if ($owned->contains($badge->id) || ! $metrics->isEarned($badge)) {
                continue;
            }

            try {
                (new UserBadge)->forceFill([
                    'user_id' => $user->id,
                    'badge_id' => $badge->id,
                    'awarded_at' => now(),
                ])->save();

                $awarded->push($badge);
                $this->notifications->badgeUnlocked($user, $badge);
            } catch (UniqueConstraintViolationException) {
                // A parallel request awarded it first. Nothing to do.
            }
        }

        return $awarded;
    }

    /**
     * Every active badge with the user's status and progress, for the badge screen.
     *
     * @return list<array{badge: Badge, earned_at: CarbonInterface|null, current: int|null}>
     */
    public function collection(User $user): array
    {
        $owned = UserBadge::where('user_id', $user->id)->get()->keyBy('badge_id');
        $metrics = new BadgeMetrics($user, $this->leaderboard);
        $items = [];

        foreach (Badge::active()->orderBy('sort_order')->orderBy('id')->get() as $badge) {
            $current = $metrics->current($badge);

            $items[] = [
                'badge' => $badge,
                'earned_at' => $owned->get($badge->id)?->awarded_at,
                // Never show more than the target, e.g. "5 / 5", not "7 / 5".
                'current' => $current === null ? null : min($current, $badge->criteria_value),
            ];
        }

        return $items;
    }
}
