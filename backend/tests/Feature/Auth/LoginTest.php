<?php

namespace Tests\Feature\Auth;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class LoginTest extends TestCase
{
    use RefreshDatabase;

    // The user factory's default password is "password".

    public function test_a_user_can_log_in_and_receives_a_token(): void
    {
        User::factory()->create(['email' => 'login@example.com']);

        $response = $this->postJson('/api/v1/auth/login', [
            'email' => 'login@example.com',
            'password' => 'password',
            'device_name' => 'Pixel 8',
        ]);

        $response->assertOk()
            ->assertJsonPath('data.token_type', 'Bearer')
            ->assertJsonPath('data.user.email', 'login@example.com');

        $this->assertNotEmpty($response->json('data.token'));
        $this->assertDatabaseHas('personal_access_tokens', ['name' => 'Pixel 8']);
    }

    public function test_the_email_is_case_insensitive(): void
    {
        User::factory()->create(['email' => 'login@example.com']);

        $this->postJson('/api/v1/auth/login', [
            'email' => 'LOGIN@Example.com',
            'password' => 'password',
        ])->assertOk();
    }

    public function test_wrong_credentials_return_the_same_error(): void
    {
        User::factory()->create(['email' => 'login@example.com']);

        $expected = [
            'message' => 'The email or password is incorrect.',
            'code' => 'INVALID_CREDENTIALS',
        ];

        $this->postJson('/api/v1/auth/login', [
            'email' => 'login@example.com',
            'password' => 'wrong-password',
        ])->assertUnauthorized()->assertExactJson($expected);

        $this->postJson('/api/v1/auth/login', [
            'email' => 'nobody@example.com',
            'password' => 'password',
        ])->assertUnauthorized()->assertExactJson($expected);
    }

    public function test_disabled_accounts_cannot_log_in(): void
    {
        User::factory()->create(['email' => 'banned@example.com', 'is_active' => false]);

        $this->postJson('/api/v1/auth/login', [
            'email' => 'banned@example.com',
            'password' => 'password',
        ])
            ->assertForbidden()
            ->assertJsonPath('code', 'ACCOUNT_DISABLED');
    }

    public function test_login_is_rate_limited(): void
    {
        for ($i = 0; $i < 10; $i++) {
            $this->postJson('/api/v1/auth/login', [
                'email' => 'nobody@example.com',
                'password' => 'wrong',
            ])->assertUnauthorized();
        }

        $this->postJson('/api/v1/auth/login', [
            'email' => 'nobody@example.com',
            'password' => 'wrong',
        ])->assertStatus(429);
    }
}
