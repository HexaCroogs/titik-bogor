<?php

namespace Tests\Feature\Gamification;

use App\Models\Cafe;
use App\Models\User;
use Database\Seeders\BadgeSeeder;
use Database\Seeders\CategorySeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Illuminate\Testing\TestResponse;
use Tests\TestCase;

class CheckInRewardsTest extends TestCase
{
    use RefreshDatabase;

    private User $user;

    protected function setUp(): void
    {
        parent::setUp();

        Carbon::setTestNow(Carbon::parse('2026-11-10 03:00:00', 'UTC'));
        config(['gamification.leaderboard.cache_seconds' => 0]);

        $this->seed(CategorySeeder::class);
        $this->seed(BadgeSeeder::class);

        $this->user = User::factory()->create();
        $this->withToken($this->user->createToken('test')->plainTextToken);
    }

    protected function tearDown(): void
    {
        Carbon::setTestNow();

        parent::tearDown();
    }

    /** A check-in at a new cafe about 75 m from where the user stands. */
    private function checkInAtNewCafe(): TestResponse
    {
        $cafe = Cafe::factory()->at(-6.5953, 106.7948)->create();

        return $this->postJson("/api/v1/cafes/{$cafe->id}/check-ins", [
            'lat' => -6.5950,
            'lng' => 106.7942,
            'accuracy' => 12,
            'captured_at' => now()->toIso8601String(),
        ]);
    }

    public function test_the_first_check_in_reports_the_first_rank_and_badge(): void
    {
        $this->checkInAtNewCafe()
            ->assertCreated()
            ->assertJsonPath('data.rank.before', null)
            ->assertJsonPath('data.rank.after', 1)
            ->assertJsonPath('data.new_badges.0.code', 'first_checkin')
            ->assertJsonPath('data.new_badges.0.name', 'Check-in Pertama')
            ->assertJsonPath('data.new_badges.0.icon', "\u{2615}");
    }

    public function test_the_response_reports_how_the_rank_changed(): void
    {
        User::factory()->create()->forceFill([
            'total_points' => 15,
            'points_reached_at' => now()->subDay(),
        ])->save();

        // 10 points: behind the rival's 15.
        $this->checkInAtNewCafe()
            ->assertCreated()
            ->assertJsonPath('data.rank.before', null)
            ->assertJsonPath('data.rank.after', 2);

        // 20 points: ahead of the rival.
        $this->checkInAtNewCafe()
            ->assertCreated()
            ->assertJsonPath('data.rank.before', 2)
            ->assertJsonPath('data.rank.after', 1);
    }

    public function test_an_earned_badge_is_not_announced_again(): void
    {
        $this->checkInAtNewCafe()->assertJsonPath('data.new_badges.0.code', 'first_checkin');

        $second = $this->checkInAtNewCafe()->assertCreated();

        $this->assertNotContains('first_checkin', $second->json('data.new_badges.*.code'));
    }

    public function test_the_fifth_check_in_unlocks_the_coffee_lover_badge(): void
    {
        $this->user->forceFill(['total_checkins' => 4])->save();

        $response = $this->checkInAtNewCafe()->assertCreated();

        $this->assertContains('coffee_lover', $response->json('data.new_badges.*.code'));
    }

    public function test_a_check_in_shows_up_on_the_leaderboard_straight_away(): void
    {
        config(['gamification.leaderboard.cache_seconds' => 30]);

        $this->getJson('/api/v1/leaderboard')->assertJsonCount(0, 'data');

        $this->checkInAtNewCafe()->assertCreated();

        $this->getJson('/api/v1/leaderboard')
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.user.id', $this->user->id)
            ->assertJsonPath('data.0.total_points', 10)
            ->assertJsonPath('meta.me.rank', 1);
    }

    public function test_a_refused_check_in_changes_no_rank_and_awards_no_badge(): void
    {
        $far = Cafe::factory()->at(-6.6200, 106.8200)->create();

        $this->postJson("/api/v1/cafes/{$far->id}/check-ins", [
            'lat' => -6.5950,
            'lng' => 106.7942,
            'captured_at' => now()->toIso8601String(),
        ])->assertStatus(422);

        $this->getJson('/api/v1/badges')->assertJsonPath('meta.earned', 0);
        $this->getJson('/api/v1/leaderboard')->assertJsonPath('meta.me', null);
    }
}
