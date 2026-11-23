<?php

namespace Tests\Feature\Gamification;

use App\Models\User;
use App\Services\Leaderboard\LeaderboardService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Tests\TestCase;

class LeaderboardTest extends TestCase
{
    use RefreshDatabase;

    private User $me;

    protected function setUp(): void
    {
        parent::setUp();

        // Tests change the board directly, so do not remember it between requests.
        config(['gamification.leaderboard.cache_seconds' => 0]);

        $this->me = User::factory()->create();
        $this->withToken($this->me->createToken('test')->plainTextToken);
    }

    /**
     * @param  array<string, mixed>  $attributes
     */
    private function player(int $points, ?string $reachedAt = '2026-11-01 10:00:00', int $checkins = 0, array $attributes = []): User
    {
        $user = User::factory()->create($attributes);

        $user->forceFill([
            'total_points' => $points,
            'total_checkins' => $checkins,
            'points_reached_at' => $reachedAt === null ? null : Carbon::parse($reachedAt, 'UTC'),
        ])->save();

        return $user;
    }

    /** @return list<int> */
    private function board(): array
    {
        return $this->getJson('/api/v1/leaderboard')->assertOk()->json('data.*.user.id');
    }

    public function test_guests_cannot_see_the_leaderboard(): void
    {
        $this->app['auth']->forgetGuards();

        $this->withHeaders(['Authorization' => ''])
            ->getJson('/api/v1/leaderboard')
            ->assertUnauthorized();
    }

    public function test_more_points_rank_higher(): void
    {
        $low = $this->player(20);
        $high = $this->player(90);
        $middle = $this->player(50);

        $this->assertSame([$high->id, $middle->id, $low->id], $this->board());
    }

    public function test_a_tie_goes_to_whoever_reached_the_score_first(): void
    {
        $later = $this->player(50, '2026-11-02 10:00:00');
        $earlier = $this->player(50, '2026-11-01 10:00:00');

        $this->assertSame([$earlier->id, $later->id], $this->board());
    }

    public function test_a_tie_on_time_goes_to_whoever_has_more_check_ins(): void
    {
        $fewer = $this->player(50, '2026-11-01 10:00:00', 3);
        $more = $this->player(50, '2026-11-01 10:00:00', 5);

        $this->assertSame([$more->id, $fewer->id], $this->board());
    }

    public function test_a_complete_tie_goes_to_the_older_account(): void
    {
        $first = $this->player(50, '2026-11-01 10:00:00', 5);
        $second = $this->player(50, '2026-11-01 10:00:00', 5);

        $this->assertSame([$first->id, $second->id], $this->board());
    }

    public function test_admins_inactive_users_and_users_without_points_are_not_ranked(): void
    {
        $player = $this->player(10);
        $this->player(500, attributes: ['role' => 'admin']);
        $this->player(500, attributes: ['is_active' => false]);
        $this->player(0);

        $this->assertSame([$player->id], $this->board());
    }

    public function test_only_the_username_is_shown_to_other_people(): void
    {
        $this->player(10, attributes: ['username' => 'someone_else', 'email' => 'private@example.com']);

        $response = $this->getJson('/api/v1/leaderboard')->assertOk();

        $this->assertSame(['id', 'username'], array_keys($response->json('data.0.user')));
        $this->assertStringNotContainsString('private@example.com', $response->getContent());
    }

    public function test_the_board_is_capped_and_my_own_rank_is_still_shown(): void
    {
        config(['gamification.leaderboard.size' => 3]);

        foreach ([100, 90, 80, 70] as $points) {
            $this->player($points);
        }
        $this->me->forceFill(['total_points' => 60, 'points_reached_at' => now()])->save();

        $response = $this->getJson('/api/v1/leaderboard')->assertOk();

        $response->assertJsonCount(3, 'data')
            ->assertJsonPath('meta.me.rank', 5)
            ->assertJsonPath('meta.me.total_points', 60)
            ->assertJsonPath('meta.total', 5)
            ->assertJsonPath('meta.size', 3);

        $this->assertNotContains($this->me->id, $response->json('data.*.user.id'));
    }

    public function test_my_own_row_is_marked(): void
    {
        $this->me->forceFill(['total_points' => 30, 'points_reached_at' => now()])->save();
        $this->player(10);

        $response = $this->getJson('/api/v1/leaderboard')->assertOk();

        $this->assertSame([true, false], $response->json('data.*.is_me'));
    }

    public function test_someone_without_points_has_no_rank(): void
    {
        $this->player(10);

        $this->getJson('/api/v1/leaderboard')
            ->assertOk()
            ->assertJsonPath('meta.me', null);
    }

    public function test_the_rank_of_everyone_matches_their_place_on_the_board(): void
    {
        $this->player(50, '2026-11-01 10:00:00');
        $this->player(50, '2026-11-01 09:00:00');
        $this->player(50, '2026-11-01 09:00:00', 3);
        $this->player(30, '2026-11-02 10:00:00');
        $this->player(30, '2026-11-02 10:00:00');
        $this->player(10, null);
        $this->player(10, '2026-11-03 10:00:00');

        $service = app(LeaderboardService::class);
        $board = $service->top(100);

        $this->assertCount(7, $board);

        foreach ($board as $row) {
            $this->assertSame($row['rank'], $service->rankOf(User::findOrFail($row['id'])), "rank of {$row['username']}");
        }
    }

    public function test_the_board_is_remembered_until_a_check_in_clears_it(): void
    {
        config(['gamification.leaderboard.cache_seconds' => 30]);
        $service = app(LeaderboardService::class);

        $this->player(10);
        $this->assertCount(1, $service->top());

        $this->player(20);
        $this->assertCount(1, $service->top());

        $service->forget();
        $this->assertCount(2, $service->top());
    }

    public function test_the_profile_shows_my_rank_and_badge_count(): void
    {
        $this->player(100);
        $this->me->forceFill(['total_points' => 50, 'points_reached_at' => now()])->save();

        $this->getJson('/api/v1/me')
            ->assertOk()
            ->assertJsonPath('data.rank', 2)
            ->assertJsonPath('data.badges_count', 0);
    }

    public function test_the_leaderboard_has_a_fast_index(): void
    {
        $indexes = DB::table('pg_indexes')->where('tablename', 'users')->pluck('indexname')->all();

        $this->assertContains('users_leaderboard_index', $indexes);
    }
}
