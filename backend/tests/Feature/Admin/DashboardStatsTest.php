<?php

namespace Tests\Feature\Admin;

use App\Enums\Role;
use App\Models\Cafe;
use App\Models\CheckIn;
use App\Models\Review;
use App\Models\User;
use App\Services\Admin\DashboardStats;
use Carbon\CarbonImmutable;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

/**
 * "Now" in these tests is 2 Dec 2026, 10:00 in Jakarta (03:00 UTC), so Jakarta's
 * midnight is 1 Dec, 17:00 UTC.
 */
class DashboardStatsTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();

        $this->travelTo(CarbonImmutable::parse('2026-12-02 03:00:00', 'UTC'));
    }

    private function stats(): DashboardStats
    {
        return app(DashboardStats::class);
    }

    /** A check-in at the given UTC moment, by its own user. */
    private function checkIn(Cafe $cafe, string $utc, ?User $user = null): CheckIn
    {
        $time = CarbonImmutable::parse($utc, 'UTC');

        return CheckIn::factory()->create([
            'user_id' => ($user ?? User::factory()->create())->id,
            'cafe_id' => $cafe->id,
            'checked_in_at' => $time,
            'check_in_date' => $time->setTimezone('Asia/Jakarta')->format('Y-m-d'),
        ]);
    }

    public function test_users_are_counted_without_admins(): void
    {
        User::factory()->count(3)->create();
        User::factory()->create(['role' => Role::Admin]);

        $this->assertSame(3, $this->stats()->users()['total']);
    }

    public function test_new_users_of_the_last_seven_days(): void
    {
        User::factory()->create(['created_at' => '2026-12-01 20:00:00']);
        // The week starts at Jakarta's midnight on 26 Nov, which is 25 Nov 17:00 UTC.
        User::factory()->create(['created_at' => '2026-11-25 17:30:00']);
        User::factory()->create(['created_at' => '2026-11-25 16:30:00']);

        $this->assertSame(2, $this->stats()->users()['joined_week']);
    }

    public function test_online_today_and_this_week_follow_last_seen(): void
    {
        User::factory()->create(['last_seen_at' => '2026-12-02 02:57:00']); // 3 minutes ago
        User::factory()->create(['last_seen_at' => '2026-12-02 02:50:00']); // 10 minutes ago
        User::factory()->create(['last_seen_at' => '2026-12-01 16:00:00']); // yesterday, Jakarta time
        User::factory()->create(['last_seen_at' => '2026-11-27 03:00:00']); // 5 days ago
        User::factory()->create(['last_seen_at' => '2026-11-20 03:00:00']); // too long ago
        User::factory()->create(); // never seen
        User::factory()->create(['role' => Role::Admin, 'last_seen_at' => '2026-12-02 02:59:00']);

        $users = $this->stats()->users();

        $this->assertSame(1, $users['online']);
        $this->assertSame(2, $users['today']);
        $this->assertSame(4, $users['week']);
    }

    public function test_cafes_visible_and_hidden(): void
    {
        Cafe::factory()->count(2)->create();
        Cafe::factory()->create(['is_active' => false]);
        Cafe::factory()->create()->delete();

        $this->assertSame(['visible' => 2, 'hidden' => 1], $this->stats()->cafes());
    }

    public function test_check_ins_today_use_jakarta_midnight(): void
    {
        $cafe = Cafe::factory()->create();
        $this->checkIn($cafe, '2026-12-01 16:59:00'); // 23:59 yesterday in Jakarta
        $this->checkIn($cafe, '2026-12-01 17:01:00'); // 00:01 today
        $this->checkIn($cafe, '2026-12-02 02:00:00');
        $this->checkIn($cafe, '2026-11-20 02:00:00'); // long ago

        $checkIns = $this->stats()->checkIns();

        $this->assertSame(2, $checkIns['today']);
        $this->assertSame(3, $checkIns['week']);
    }

    public function test_check_ins_per_day_has_every_day_and_groups_by_jakarta_date(): void
    {
        $cafe = Cafe::factory()->create();
        $this->checkIn($cafe, '2026-12-01 16:59:00'); // 1 Dec in Jakarta
        $this->checkIn($cafe, '2026-12-01 17:01:00'); // 2 Dec in Jakarta
        $this->checkIn($cafe, '2026-12-02 01:00:00'); // 2 Dec

        $perDay = $this->stats()->checkInsPerDay(4);

        $this->assertSame(['2026-11-29', '2026-11-30', '2026-12-01', '2026-12-02'], array_keys($perDay));
        $this->assertSame([0, 0, 1, 2], array_values($perDay));
    }

    public function test_reviews_count_only_visible_ones_in_the_average(): void
    {
        $cafe = Cafe::factory()->create();
        $review = fn (int $rating, bool $hidden = false) => Review::factory()->create([
            'user_id' => User::factory()->create()->id,
            'cafe_id' => $cafe->id,
            'rating' => $rating,
            'is_hidden' => $hidden,
        ]);
        $review(5);
        $review(4);
        $review(1, hidden: true);

        $this->assertSame(['visible' => 2, 'hidden' => 1, 'average' => 4.5], $this->stats()->reviews());
    }

    public function test_without_reviews_there_is_no_average(): void
    {
        $this->assertSame(['visible' => 0, 'hidden' => 0, 'average' => null], $this->stats()->reviews());
    }

    public function test_top_cafes_are_the_most_visited_of_the_last_30_days(): void
    {
        $busy = Cafe::factory()->create(['name' => 'Ramai']);
        $quiet = Cafe::factory()->create(['name' => 'Sepi']);
        $old = Cafe::factory()->create(['name' => 'Dulu']);
        Cafe::factory()->create(['name' => 'Kosong']);

        $this->checkIn($busy, '2026-12-01 03:00:00');
        $this->checkIn($busy, '2026-11-30 03:00:00');
        $this->checkIn($quiet, '2026-11-15 03:00:00');
        $this->checkIn($old, '2026-10-01 03:00:00');

        $top = $this->stats()->topCafes()->get();

        $this->assertSame(['Ramai', 'Sepi'], $top->pluck('name')->all());
        $this->assertSame([2, 1], $top->pluck('visits')->map(fn ($visits) => (int) $visits)->all());
    }

    public function test_top_users_follow_the_leaderboard_order(): void
    {
        User::factory()->create(['username' => 'ayu', 'total_points' => 30, 'points_reached_at' => '2026-11-02 03:00:00']);
        User::factory()->create(['username' => 'budi', 'total_points' => 50, 'points_reached_at' => '2026-11-03 03:00:00']);
        User::factory()->create(['username' => 'cici', 'total_points' => 30, 'points_reached_at' => '2026-11-01 03:00:00']);
        User::factory()->create(['username' => 'dodi', 'total_points' => 0]);
        User::factory()->create(['username' => 'admin1', 'role' => Role::Admin, 'total_points' => 99]);

        $this->assertSame(['budi', 'cici', 'ayu'], $this->stats()->topUsers()->pluck('username')->all());
    }
}
