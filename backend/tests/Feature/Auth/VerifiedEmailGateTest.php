<?php

namespace Tests\Feature\Auth;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class VerifiedEmailGateTest extends TestCase
{
    use RefreshDatabase;

    public function test_checking_in_needs_a_verified_email(): void
    {
        $this->actingAs(User::factory()->unverified()->create(), 'sanctum')
            ->postJson('/api/v1/cafes/1/check-ins', ['latitude' => -6.59, 'longitude' => 106.79, 'accuracy' => 10])
            ->assertForbidden()
            ->assertJsonPath('code', 'EMAIL_NOT_VERIFIED');
    }

    public function test_writing_and_editing_reviews_need_a_verified_email(): void
    {
        $user = User::factory()->unverified()->create();

        $this->actingAs($user, 'sanctum')
            ->postJson('/api/v1/cafes/1/reviews', ['rating' => 5])
            ->assertForbidden()
            ->assertJsonPath('code', 'EMAIL_NOT_VERIFIED');

        $this->actingAs($user, 'sanctum')
            ->putJson('/api/v1/reviews/1', ['rating' => 5])
            ->assertForbidden()
            ->assertJsonPath('code', 'EMAIL_NOT_VERIFIED');
    }

    public function test_looking_around_is_open_to_everybody(): void
    {
        $this->actingAs(User::factory()->unverified()->create(), 'sanctum');

        $this->getJson('/api/v1/cafes')->assertOk();
        $this->getJson('/api/v1/categories')->assertOk();
        $this->getJson('/api/v1/leaderboard')->assertOk();
        $this->getJson('/api/v1/badges')->assertOk();
        $this->getJson('/api/v1/me')->assertOk();
    }

    public function test_a_verified_user_is_not_stopped(): void
    {
        // Whatever the answer is (the cafe does not exist), it is not the gate's.
        $response = $this->actingAs(User::factory()->create(), 'sanctum')
            ->postJson('/api/v1/cafes/999999/check-ins', ['latitude' => -6.59, 'longitude' => 106.79, 'accuracy' => 10]);

        $this->assertNotSame('EMAIL_NOT_VERIFIED', $response->json('code'));
    }

    public function test_admins_are_not_asked(): void
    {
        $admin = User::factory()->admin()->unverified()->create();

        $response = $this->actingAs($admin, 'sanctum')
            ->postJson('/api/v1/cafes/999999/check-ins', ['latitude' => -6.59, 'longitude' => 106.79, 'accuracy' => 10]);

        $this->assertNotSame('EMAIL_NOT_VERIFIED', $response->json('code'));
    }
}
