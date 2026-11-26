<?php

namespace Tests\Feature\Gamification;

use App\Models\Badge;
use App\Models\Cafe;
use App\Models\Category;
use App\Models\CheckIn;
use App\Models\User;
use App\Models\UserBadge;
use App\Services\Badges\BadgeService;
use Database\Seeders\BadgeSeeder;
use Database\Seeders\CategorySeeder;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Tests\TestCase;

class BadgeTest extends TestCase
{
    use RefreshDatabase;

    private User $user;

    protected function setUp(): void
    {
        parent::setUp();

        config(['gamification.leaderboard.cache_seconds' => 0]);
        $this->seed(CategorySeeder::class);
        $this->seed(BadgeSeeder::class);

        $this->user = User::factory()->create();
        $this->withToken($this->user->createToken('test')->plainTextToken);
    }

    /** @return list<string> */
    private function evaluate(?User $user = null): array
    {
        return app(BadgeService::class)->evaluate($user ?? $this->user->refresh())->pluck('code')->all();
    }

    private function totalCheckins(int $count): void
    {
        $this->user->forceFill(['total_checkins' => $count])->save();
    }

    public function test_the_seeder_creates_the_badges_from_the_design(): void
    {
        $codes = Badge::orderBy('sort_order')->pluck('code')->all();

        $this->assertSame(
            ['first_checkin', 'coffee_lover', 'loyal_regular', 'explorer', 'night_owl', 'top_10'],
            array_slice($codes, 0, 6),
        );
        $this->assertCount(4, Badge::where('code', 'like', 'category_master_%')->get());
    }

    public function test_pengulas_starts_switched_on_and_the_thin_categories_start_switched_off(): void
    {
        $this->assertTrue(Badge::where('code', 'reviewer')->firstOrFail()->is_active);
        $this->assertTrue(Badge::where('code', 'category_master_kafe')->firstOrFail()->is_active);
        $this->assertTrue(Badge::where('code', 'category_master_warkop')->firstOrFail()->is_active);
        $this->assertFalse(Badge::where('code', 'category_master_warmindo')->firstOrFail()->is_active);
        $this->assertFalse(Badge::where('code', 'category_master_lainnya')->firstOrFail()->is_active);
    }

    public function test_the_seeder_never_switches_an_existing_badge_on_or_off(): void
    {
        Badge::where('code', 'first_checkin')->update(['is_active' => false]);
        Badge::where('code', 'category_master_warmindo')->update(['is_active' => true]);
        $this->seed(BadgeSeeder::class);

        $this->assertFalse(Badge::where('code', 'first_checkin')->firstOrFail()->is_active);
        $this->assertTrue(Badge::where('code', 'category_master_warmindo')->firstOrFail()->is_active);
    }

    public function test_seeding_twice_does_not_duplicate_badges(): void
    {
        $before = Badge::count();

        $this->seed(BadgeSeeder::class);

        $this->assertSame($before, Badge::count());
    }

    public function test_check_in_counts_unlock_the_matching_badges(): void
    {
        $this->totalCheckins(5);

        $this->assertSame(['first_checkin', 'coffee_lover'], $this->evaluate());

        $this->totalCheckins(10);
        $this->assertSame(['loyal_regular'], $this->evaluate());
    }

    public function test_a_badge_is_only_awarded_once(): void
    {
        $this->totalCheckins(1);

        $this->assertSame(['first_checkin'], $this->evaluate());
        $this->assertSame([], $this->evaluate());
        $this->assertSame(1, UserBadge::where('user_id', $this->user->id)->count());
    }

    public function test_switched_off_badges_are_never_awarded(): void
    {
        Badge::where('code', 'first_checkin')->update(['is_active' => false]);
        $this->totalCheckins(1);

        $this->assertSame([], $this->evaluate());
    }

    public function test_different_places_count_but_repeat_visits_do_not(): void
    {
        foreach (range(1, 5) as $day) {
            CheckIn::factory()->create([
                'user_id' => $this->user->id,
                'cafe_id' => Cafe::factory()->create()->id,
            ]);
        }
        $this->assertContains('explorer', $this->evaluate());

        $other = User::factory()->create();
        $sameCafe = Cafe::factory()->create();
        foreach (range(1, 6) as $day) {
            CheckIn::factory()->create([
                'user_id' => $other->id,
                'cafe_id' => $sameCafe->id,
                'check_in_date' => "2026-11-0{$day}",
            ]);
        }
        $this->assertNotContains('explorer', $this->evaluate($other));
    }

    public function test_night_check_ins_are_counted_in_jakarta_time(): void
    {
        // [UTC time, counts as night?] Jakarta is seven hours ahead of UTC.
        $times = [
            ['2026-11-10 11:59:00', false], // 18:59 in Jakarta
            ['2026-11-10 12:00:00', true],  // 19:00
            ['2026-11-10 21:59:00', true],  // 04:59 the next day
            ['2026-11-10 22:00:00', false], // 05:00
            ['2026-11-10 06:00:00', false], // 13:00
        ];

        foreach ($times as [$utc, $_]) {
            CheckIn::factory()->create([
                'user_id' => $this->user->id,
                'cafe_id' => Cafe::factory()->create()->id,
                'checked_in_at' => Carbon::parse($utc, 'UTC'),
            ]);
        }

        // Only two of the five are night check-ins: not enough for "Kopi Malam" yet.
        $this->assertNotContains('night_owl', $this->evaluate());

        CheckIn::factory()->create([
            'user_id' => $this->user->id,
            'cafe_id' => Cafe::factory()->create()->id,
            'checked_in_at' => Carbon::parse('2026-11-10 15:00:00', 'UTC'), // 22:00
        ]);

        $this->assertContains('night_owl', $this->evaluate());
    }

    public function test_check_ins_in_one_category_earn_that_categorys_badge_only(): void
    {
        $warkop = Category::where('slug', 'warkop')->firstOrFail();

        foreach (range(1, 5) as $i) {
            CheckIn::factory()->create([
                'user_id' => $this->user->id,
                'cafe_id' => Cafe::factory()->create(['category_id' => $warkop->id])->id,
            ]);
        }

        $codes = $this->evaluate();

        $this->assertContains('category_master_warkop', $codes);
        $this->assertNotContains('category_master_kafe', $codes);
    }

    public function test_the_top_ten_badge_follows_the_leaderboard(): void
    {
        foreach (range(100, 91) as $points) {
            User::factory()->create()->forceFill([
                'total_points' => $points,
                'points_reached_at' => now()->subDay(),
            ])->save();
        }

        // Eleventh place.
        $this->user->forceFill(['total_points' => 50, 'points_reached_at' => now()])->save();
        $this->assertNotContains('top_10', $this->evaluate());

        // Sixth place.
        $this->user->forceFill(['total_points' => 95])->save();
        $this->assertContains('top_10', $this->evaluate());
    }

    public function test_the_badge_screen_shows_progress_and_what_is_earned(): void
    {
        $this->totalCheckins(3);
        Badge::where('code', 'first_checkin')->firstOrFail();
        (new UserBadge)->forceFill([
            'user_id' => $this->user->id,
            'badge_id' => Badge::where('code', 'first_checkin')->value('id'),
            'awarded_at' => now(),
        ])->save();

        $response = $this->getJson('/api/v1/badges')->assertOk();
        $badges = collect($response->json('data'))->keyBy('code');

        $this->assertTrue($badges['first_checkin']['earned']);
        $this->assertNotNull($badges['first_checkin']['earned_at']);

        $this->assertFalse($badges['coffee_lover']['earned']);
        $this->assertSame(['current' => 3, 'target' => 5], $badges['coffee_lover']['progress']);

        // Capped at the target, and rank badges have no counter.
        $this->assertSame(['current' => 3, 'target' => 10], $badges['loyal_regular']['progress']);
        $this->assertNull($badges['top_10']['progress']);

        // Pengulas counts reviews, and nobody has written one yet.
        $this->assertSame(['current' => 0, 'target' => 3], $badges['reviewer']['progress']);

        // Nine badges are switched on: the warmindo and lainnya masters are off.
        $response->assertJsonPath('meta.earned', 1)->assertJsonPath('meta.total', 9);
        $this->assertArrayNotHasKey('category_master_warmindo', $badges->all());
        $this->assertArrayNotHasKey('category_master_lainnya', $badges->all());
    }

    public function test_progress_never_goes_past_the_target(): void
    {
        $this->totalCheckins(12);

        $badges = collect($this->getJson('/api/v1/badges')->json('data'))->keyBy('code');

        $this->assertSame(['current' => 1, 'target' => 1], $badges['first_checkin']['progress']);
    }

    public function test_deleting_the_account_deletes_its_badges(): void
    {
        $this->totalCheckins(1);
        $this->evaluate();
        $this->assertSame(1, UserBadge::count());

        $this->deleteJson('/api/v1/me', ['password' => 'password'])->assertNoContent();

        $this->assertSame(0, UserBadge::count());
    }

    public function test_the_database_allows_a_badge_only_once_per_user(): void
    {
        $badgeId = Badge::where('code', 'first_checkin')->value('id');
        $row = ['user_id' => $this->user->id, 'badge_id' => $badgeId, 'awarded_at' => now()];

        DB::table('user_badges')->insert($row);

        $this->expectException(UniqueConstraintViolationException::class);

        DB::table('user_badges')->insert($row);
    }
}
