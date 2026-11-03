<?php

namespace Tests\Feature\Auth;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class LogoutTest extends TestCase
{
    use RefreshDatabase;

    private function login(string $email, string $device): string
    {
        return $this->postJson('/api/v1/auth/login', [
            'email' => $email,
            'password' => 'password',
            'device_name' => $device,
        ])->assertOk()->json('data.token');
    }

    public function test_logout_revokes_only_the_current_token(): void
    {
        User::factory()->create(['email' => 'logout@example.com']);

        $phone = $this->login('logout@example.com', 'phone');
        $tablet = $this->login('logout@example.com', 'tablet');
        $this->assertDatabaseCount('personal_access_tokens', 2);

        $this->withToken($phone)->postJson('/api/v1/auth/logout')->assertNoContent();
        $this->assertDatabaseCount('personal_access_tokens', 1);

        // The test app keeps the resolved user between requests; reset it so
        // the revoked token is actually checked again.
        $this->app['auth']->forgetGuards();
        $this->withToken($phone)->postJson('/api/v1/auth/logout')->assertUnauthorized();

        $this->app['auth']->forgetGuards();
        $this->withToken($tablet)->postJson('/api/v1/auth/logout')->assertNoContent();
        $this->assertDatabaseCount('personal_access_tokens', 0);
    }

    public function test_logout_requires_authentication(): void
    {
        $this->postJson('/api/v1/auth/logout')
            ->assertUnauthorized()
            ->assertJsonPath('code', 'UNAUTHENTICATED');
    }
}
