<?php

namespace Tests\Feature\Auth;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Tests\TestCase;

class RegisterTest extends TestCase
{
    use RefreshDatabase;

    /**
     * @param  array<string, mixed>  $overrides
     * @return array<string, mixed>
     */
    private function payload(array $overrides = []): array
    {
        return array_merge([
            'name' => 'Fauzan Abdullah',
            'username' => 'fauzan_dev',
            'email' => 'fauzan@example.com',
            'password' => 'secret-pass-123',
        ], $overrides);
    }

    public function test_a_user_can_register_and_receives_a_token(): void
    {
        $response = $this->postJson('/api/v1/auth/register', $this->payload());

        $response->assertCreated()
            ->assertJsonPath('data.token_type', 'Bearer')
            ->assertJsonPath('data.user.username', 'fauzan_dev')
            ->assertJsonPath('data.user.role', 'user')
            ->assertJsonPath('data.user.total_points', 0)
            ->assertJsonMissingPath('data.user.password');

        $this->assertNotEmpty($response->json('data.token'));
        $this->assertDatabaseHas('users', ['email' => 'fauzan@example.com']);
    }

    public function test_the_password_is_stored_hashed(): void
    {
        $this->postJson('/api/v1/auth/register', $this->payload())->assertCreated();

        $user = User::where('email', 'fauzan@example.com')->firstOrFail();

        $this->assertNotSame('secret-pass-123', $user->password);
        $this->assertTrue(Hash::check('secret-pass-123', $user->password));
    }

    public function test_username_and_email_are_normalized_to_lowercase(): void
    {
        $this->postJson('/api/v1/auth/register', $this->payload([
            'username' => 'Fauzan_Dev',
            'email' => 'Fauzan@Example.COM',
        ]))->assertCreated();

        $this->assertDatabaseHas('users', [
            'username' => 'fauzan_dev',
            'email' => 'fauzan@example.com',
        ]);
    }

    public function test_duplicate_username_and_email_are_rejected_case_insensitively(): void
    {
        User::factory()->create(['username' => 'taken_name', 'email' => 'taken@example.com']);

        $this->postJson('/api/v1/auth/register', $this->payload([
            'username' => 'TAKEN_NAME',
            'email' => 'Taken@Example.com',
        ]))
            ->assertStatus(422)
            ->assertJsonPath('code', 'VALIDATION_FAILED')
            ->assertJsonValidationErrors(['username', 'email']);
    }

    public function test_weak_passwords_are_rejected(): void
    {
        foreach (['short1', 'onlylettersnonumbers', '1234567890123'] as $password) {
            $this->postJson('/api/v1/auth/register', $this->payload(['password' => $password]))
                ->assertStatus(422)
                ->assertJsonValidationErrors('password');
        }
    }

    public function test_invalid_usernames_are_rejected(): void
    {
        foreach (['ab', 'has space', 'bad-char!', 'admin', str_repeat('a', 21)] as $username) {
            $this->postJson('/api/v1/auth/register', $this->payload(['username' => $username]))
                ->assertStatus(422)
                ->assertJsonValidationErrors('username');
        }
    }

    public function test_clients_cannot_choose_their_own_role(): void
    {
        $this->postJson('/api/v1/auth/register', $this->payload(['role' => 'admin']))
            ->assertCreated()
            ->assertJsonPath('data.user.role', 'user');

        $this->assertDatabaseHas('users', ['email' => 'fauzan@example.com', 'role' => 'user']);
    }

    public function test_registration_is_rate_limited(): void
    {
        for ($i = 0; $i < 10; $i++) {
            $this->postJson('/api/v1/auth/register', [])->assertStatus(422);
        }

        $this->postJson('/api/v1/auth/register', [])
            ->assertStatus(429)
            ->assertJsonPath('code', 'TOO_MANY_REQUESTS');
    }
}
