<?php

namespace Tests\Feature\Admin;

use App\Enums\BadgeCriteria;
use App\Exceptions\AdminActionException;
use App\Models\AdminLog;
use App\Models\Badge;
use App\Models\Cafe;
use App\Models\CheckIn;
use App\Models\DeviceToken;
use App\Models\PointTransaction;
use App\Models\Review;
use App\Models\User;
use App\Models\UserBadge;
use App\Services\Admin\UserAdmin;
use App\Services\Leaderboard\LeaderboardService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class UserAdminTest extends TestCase
{
    use RefreshDatabase;

    private function checkIn(User $user, int $daysAgo, int $points = 10): CheckIn
    {
        $at = now()->subDays($daysAgo);

        return CheckIn::factory()->create([
            'user_id' => $user->id,
            'checked_in_at' => $at,
            'check_in_date' => $at->toDateString(),
            'points_awarded' => $points,
        ]);
    }

    private function badgeFor(User $user): UserBadge
    {
        $badge = Badge::create([
            'code' => 'test_badge',
            'name' => 'Test badge',
            'description' => 'For tests',
            'icon' => 'x',
            'criteria_type' => BadgeCriteria::TotalCheckins,
            'criteria_value' => 1,
            'sort_order' => 1,
            'is_active' => true,
        ]);

        $userBadge = new UserBadge;
        $userBadge->forceFill(['user_id' => $user->id, 'badge_id' => $badge->id, 'awarded_at' => now()])->save();

        return $userBadge;
    }

    private function service(): UserAdmin
    {
        return app(UserAdmin::class);
    }

    public function test_removing_a_check_in_takes_its_points_back(): void
    {
        $user = User::factory()->create(['total_points' => 20, 'total_checkins' => 2, 'points_reached_at' => now()]);
        $first = $this->checkIn($user, 2);
        $second = $this->checkIn($user, 1);

        $this->service()->removeCheckIn($second);

        $user->refresh();
        $this->assertSame(10, $user->total_points);
        $this->assertSame(1, $user->total_checkins);
        $this->assertDatabaseMissing('check_ins', ['id' => $second->id]);
        $this->assertDatabaseHas('check_ins', ['id' => $first->id]);

        // The score was last reached at the remaining check-in.
        $this->assertSame(
            $first->fresh()->checked_in_at->toIso8601String(),
            $user->points_reached_at->toIso8601String(),
        );

        $this->assertDatabaseHas('point_transactions', [
            'user_id' => $user->id,
            'points' => -10,
            'reason' => 'admin_removal',
            'reference_type' => CheckIn::class,
            'reference_id' => $second->id,
        ]);
    }

    public function test_removing_the_last_check_in_resets_the_user(): void
    {
        $user = User::factory()->create(['total_points' => 10, 'total_checkins' => 1, 'points_reached_at' => now()]);
        $checkIn = $this->checkIn($user, 0);

        $this->service()->removeCheckIn($checkIn);

        $user->refresh();
        $this->assertSame(0, $user->total_points);
        $this->assertSame(0, $user->total_checkins);
        $this->assertNull($user->points_reached_at);
    }

    public function test_totals_never_go_below_zero(): void
    {
        // Totals that were already too low must not turn negative.
        $user = User::factory()->create(['total_points' => 3, 'total_checkins' => 0]);
        $checkIn = $this->checkIn($user, 0);

        $this->service()->removeCheckIn($checkIn);

        $user->refresh();
        $this->assertSame(0, $user->total_points);
        $this->assertSame(0, $user->total_checkins);
    }

    public function test_removing_a_check_in_updates_the_leaderboard(): void
    {
        $user = User::factory()->create(['total_points' => 10, 'total_checkins' => 1, 'points_reached_at' => now()]);
        $checkIn = $this->checkIn($user, 0);

        $this->assertCount(1, app(LeaderboardService::class)->top());

        $this->service()->removeCheckIn($checkIn);

        $this->assertSame([], app(LeaderboardService::class)->top());
    }

    public function test_the_day_is_free_again_after_a_removal(): void
    {
        $user = User::factory()->create(['total_points' => 10, 'total_checkins' => 1]);
        $checkIn = $this->checkIn($user, 0);

        $this->service()->removeCheckIn($checkIn);

        // The same user, cafe and day fit the unique index again.
        CheckIn::factory()->create([
            'user_id' => $user->id,
            'cafe_id' => $checkIn->cafe_id,
            'check_in_date' => $checkIn->check_in_date->toDateString(),
        ]);

        $this->assertSame(1, CheckIn::where('user_id', $user->id)->count());
    }

    public function test_removing_a_check_in_twice_takes_the_points_back_once(): void
    {
        $user = User::factory()->create(['total_points' => 20, 'total_checkins' => 2]);
        $checkIn = $this->checkIn($user, 0);

        $this->service()->removeCheckIn($checkIn);
        $this->service()->removeCheckIn($checkIn);

        $this->assertSame(10, $user->fresh()->total_points);
        $this->assertSame(1, PointTransaction::where('reason', 'admin_removal')->count());
    }

    public function test_badges_stay_when_a_check_in_is_removed(): void
    {
        $user = User::factory()->create(['total_points' => 10, 'total_checkins' => 1]);
        $checkIn = $this->checkIn($user, 0);
        $userBadge = $this->badgeFor($user);

        $this->service()->removeCheckIn($checkIn);

        $this->assertDatabaseHas('user_badges', ['id' => $userBadge->id]);
    }

    public function test_a_badge_can_be_taken_back(): void
    {
        $admin = User::factory()->admin()->create();
        $user = User::factory()->create();
        $userBadge = $this->badgeFor($user);

        $this->actingAs($admin);
        $this->service()->revokeBadge($userBadge);

        $this->assertDatabaseMissing('user_badges', ['id' => $userBadge->id]);

        $log = AdminLog::where('action', 'badge.revoked')->firstOrFail();
        $this->assertSame($user->id, $log->subject_id);
        $this->assertSame('Test badge', $log->getAttribute('changes')['badge']);
    }

    public function test_removing_a_check_in_is_logged_only_for_a_signed_in_admin(): void
    {
        $user = User::factory()->create(['total_points' => 20, 'total_checkins' => 2]);
        $first = $this->checkIn($user, 2);
        $second = $this->checkIn($user, 1);

        // Nobody signed in (a script, say): the change happens, nothing is logged.
        $this->service()->removeCheckIn($first);
        $this->assertSame(0, AdminLog::count());

        $admin = User::factory()->admin()->create(['username' => 'boss']);
        $this->actingAs($admin);
        $this->service()->removeCheckIn($second);

        $log = AdminLog::where('action', 'checkin.removed')->firstOrFail();
        $this->assertSame('boss', $log->admin_name);
        $this->assertSame('user', $log->subject_type);
        $this->assertSame($user->id, $log->subject_id);
        $this->assertSame($user->username, $log->subject_label);

        $changes = $log->getAttribute('changes');
        $this->assertSame(10, $changes['points_removed']);
        $this->assertSame(0, $changes['points_now']);
        $this->assertSame($second->cafe->name, $changes['cafe']);
    }

    public function test_blocking_signs_the_user_out_and_removes_their_devices(): void
    {
        $admin = User::factory()->admin()->create();
        $user = User::factory()->create(['total_points' => 10, 'total_checkins' => 1, 'points_reached_at' => now()]);
        $user->createToken('phone');
        DeviceToken::create(['user_id' => $user->id, 'token' => 'abc', 'platform' => 'android']);

        $this->assertCount(1, app(LeaderboardService::class)->top());

        $this->actingAs($admin);
        $this->service()->block($user);

        $this->assertFalse($user->fresh()->is_active);
        $this->assertSame(0, $user->tokens()->count());
        $this->assertSame(0, DeviceToken::where('user_id', $user->id)->count());
        $this->assertSame([], app(LeaderboardService::class)->top());
        $this->assertDatabaseHas('admin_logs', ['action' => 'user.blocked', 'subject_id' => $user->id]);
    }

    public function test_a_blocked_user_cannot_use_the_api(): void
    {
        $user = User::factory()->create();
        $token = $user->createToken('phone')->plainTextToken;

        $this->service()->block($user);

        // The token is gone, so the request is refused.
        $this->withToken($token)->getJson('/api/v1/me')->assertUnauthorized();
    }

    public function test_unblocking_lets_the_user_back_in(): void
    {
        $admin = User::factory()->admin()->create();
        $user = User::factory()->create(['is_active' => false]);

        $this->actingAs($admin);
        $this->service()->unblock($user);

        $this->assertTrue($user->fresh()->is_active);
        $this->assertDatabaseHas('admin_logs', ['action' => 'user.unblocked', 'subject_id' => $user->id]);
    }

    public function test_admin_accounts_cannot_be_blocked_or_deleted(): void
    {
        $other = User::factory()->admin()->create();

        foreach (['block', 'unblock', 'delete'] as $method) {
            try {
                $this->service()->{$method}($other);
                $this->fail("{$method} should have been refused");
            } catch (AdminActionException) {
                // Expected.
            }
        }

        $this->assertTrue($other->fresh()->is_active);
        $this->assertDatabaseHas('users', ['id' => $other->id]);
    }

    public function test_deleting_an_account_removes_everything_and_fixes_ratings(): void
    {
        $admin = User::factory()->admin()->create();
        $user = User::factory()->create(['total_points' => 10, 'total_checkins' => 1, 'points_reached_at' => now()]);
        $checkIn = $this->checkIn($user, 0);
        $this->badgeFor($user);
        $user->createToken('phone');
        DeviceToken::create(['user_id' => $user->id, 'token' => 'abc', 'platform' => 'android']);

        $cafe = Cafe::factory()->create(['rating_avg' => 5, 'rating_count' => 1]);
        Review::factory()->create(['user_id' => $user->id, 'cafe_id' => $cafe->id, 'rating' => 5]);

        $this->assertCount(1, app(LeaderboardService::class)->top());

        $this->actingAs($admin);
        $this->service()->delete($user);

        $this->assertDatabaseMissing('users', ['id' => $user->id]);
        $this->assertDatabaseMissing('check_ins', ['id' => $checkIn->id]);
        $this->assertSame(0, UserBadge::where('user_id', $user->id)->count());
        $this->assertSame(0, DeviceToken::where('user_id', $user->id)->count());
        $this->assertSame(0, Review::withTrashed()->where('user_id', $user->id)->count());
        $this->assertSame(0, $cafe->fresh()->rating_count);
        $this->assertSame([], app(LeaderboardService::class)->top());

        $log = AdminLog::where('action', 'user.deleted')->firstOrFail();
        $this->assertSame($user->username, $log->subject_label);
        $this->assertSame(10, $log->getAttribute('changes')['points']);
        $this->assertSame(1, $log->getAttribute('changes')['reviews']);
    }

    public function test_update_changes_only_the_allowed_fields_and_logs_them(): void
    {
        $admin = User::factory()->admin()->create();
        $user = User::factory()->create(['username' => 'old_name']);

        $this->actingAs($admin);
        $this->service()->update($user, [
            'username' => 'new_name',
            'role' => 'admin',
            'total_points' => 999,
            'is_active' => false,
        ]);

        $user->refresh();
        $this->assertSame('new_name', $user->username);
        $this->assertFalse($user->isAdmin());
        $this->assertSame(0, $user->total_points);
        $this->assertTrue($user->is_active);

        $changes = AdminLog::where('action', 'user.updated')->firstOrFail()->getAttribute('changes');
        $this->assertEquals(['username' => ['from' => 'old_name', 'to' => 'new_name']], $changes);
    }

    public function test_update_without_changes_logs_nothing(): void
    {
        $admin = User::factory()->admin()->create();
        $user = User::factory()->create();

        $this->actingAs($admin);
        $this->service()->update($user, ['name' => $user->name]);

        $this->assertSame(0, AdminLog::count());
    }
}
