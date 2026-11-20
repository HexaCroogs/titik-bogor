<?php

namespace Tests\Feature\CheckIns;

use App\Models\Cafe;
use App\Models\CheckIn;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class CheckInHistoryTest extends TestCase
{
    use RefreshDatabase;

    private User $user;

    protected function setUp(): void
    {
        parent::setUp();

        $this->user = User::factory()->create();
        $this->withToken($this->user->createToken('test')->plainTextToken);
    }

    public function test_guests_cannot_see_a_history(): void
    {
        $this->app['auth']->forgetGuards();

        $this->withHeaders(['Authorization' => ''])
            ->getJson('/api/v1/me/check-ins')
            ->assertUnauthorized();
    }

    public function test_the_history_lists_only_my_check_ins_newest_first(): void
    {
        $old = CheckIn::factory()->create([
            'user_id' => $this->user->id,
            'cafe_id' => Cafe::factory()->create(['name' => 'Oldest']),
            'checked_in_at' => now()->subDays(2),
            'check_in_date' => now()->subDays(2)->toDateString(),
        ]);
        CheckIn::factory()->create([
            'user_id' => $this->user->id,
            'cafe_id' => Cafe::factory()->create(['name' => 'Newest']),
            'checked_in_at' => now(),
        ]);
        CheckIn::factory()->create(['cafe_id' => Cafe::factory()->create(['name' => 'Someone else'])]);

        $response = $this->getJson('/api/v1/me/check-ins')
            ->assertOk()
            ->assertJsonCount(2, 'data')
            ->assertJsonPath('data.0.cafe.name', 'Newest')
            ->assertJsonPath('data.1.cafe.name', 'Oldest')
            ->assertJsonPath('data.1.id', $old->id)
            ->assertJsonPath('data.0.points_awarded', 10)
            ->assertJsonPath('meta.total', 2);

        $this->assertSame(['Newest', 'Oldest'], $response->json('data.*.cafe.name'));
    }

    public function test_the_history_is_paginated(): void
    {
        foreach (range(1, 5) as $day) {
            CheckIn::factory()->create([
                'user_id' => $this->user->id,
                'checked_in_at' => now()->subDays($day),
                'check_in_date' => now()->subDays($day)->toDateString(),
            ]);
        }

        $this->getJson('/api/v1/me/check-ins?per_page=2')
            ->assertOk()
            ->assertJsonCount(2, 'data')
            ->assertJsonPath('meta.last_page', 3);

        $this->getJson('/api/v1/me/check-ins?per_page=500')
            ->assertStatus(422)
            ->assertJsonValidationErrors('per_page');
    }

    public function test_a_deleted_cafe_still_shows_its_name_in_the_history(): void
    {
        $cafe = Cafe::factory()->create(['name' => 'Gone But Remembered']);
        CheckIn::factory()->create(['user_id' => $this->user->id, 'cafe_id' => $cafe->id]);
        $cafe->delete();

        $this->getJson('/api/v1/me/check-ins')
            ->assertOk()
            ->assertJsonPath('data.0.cafe.name', 'Gone But Remembered');
    }

    public function test_the_cafe_detail_tells_the_app_the_check_in_rules(): void
    {
        $cafe = Cafe::factory()->create();

        $this->getJson("/api/v1/cafes/{$cafe->id}")
            ->assertOk()
            ->assertJsonPath('data.check_in.radius_m', 100)
            ->assertJsonPath('data.check_in.points', 10)
            ->assertJsonPath('data.check_in.checked_in_today', false);

        CheckIn::factory()->create(['user_id' => $this->user->id, 'cafe_id' => $cafe->id]);

        $this->getJson("/api/v1/cafes/{$cafe->id}")
            ->assertJsonPath('data.check_in.checked_in_today', true);
    }

    public function test_someone_elses_check_in_does_not_count_as_mine(): void
    {
        $cafe = Cafe::factory()->create();
        CheckIn::factory()->create(['cafe_id' => $cafe->id]);

        $this->getJson("/api/v1/cafes/{$cafe->id}")
            ->assertJsonPath('data.check_in.checked_in_today', false);
    }
}
