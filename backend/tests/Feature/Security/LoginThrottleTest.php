<?php

namespace Tests\Feature\Security;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class LoginThrottleTest extends TestCase
{
    use RefreshDatabase;

    private function attempt(string $email, string $ip, string $password = 'wrong-password-1')
    {
        return $this->withServerVariables(['REMOTE_ADDR' => $ip])
            ->postJson('/api/v1/auth/login', ['email' => $email, 'password' => $password]);
    }

    public function test_one_address_gets_ten_attempts_a_minute(): void
    {
        for ($i = 1; $i <= 10; $i++) {
            $this->attempt("nobody{$i}@example.com", '10.0.0.1')->assertStatus(401);
        }

        $this->attempt('nobody11@example.com', '10.0.0.1')
            ->assertStatus(429)
            ->assertJsonPath('code', 'TOO_MANY_REQUESTS');
    }

    public function test_one_email_gets_twenty_attempts_an_hour_from_any_addresses(): void
    {
        for ($i = 1; $i <= 20; $i++) {
            $this->attempt('victim@example.com', "10.1.0.{$i}")->assertStatus(401);
        }

        // A new address, but the same account: stopped.
        $this->attempt('victim@example.com', '10.1.0.99')->assertStatus(429);

        // Another account from that address is still fine.
        $this->attempt('someone-else@example.com', '10.1.0.99')->assertStatus(401);
    }

    public function test_the_email_limit_ignores_capital_letters(): void
    {
        for ($i = 1; $i <= 20; $i++) {
            $this->attempt($i % 2 === 0 ? 'VICTIM@example.com' : 'victim@example.com', "10.2.0.{$i}")->assertStatus(401);
        }

        $this->attempt('Victim@Example.com', '10.2.0.99')->assertStatus(429);
    }

    public function test_a_real_login_still_works_and_looks_the_same_as_a_wrong_one_to_the_outside(): void
    {
        $user = User::factory()->create(['email' => 'real@example.com', 'password' => 'right-pass-123']);

        $this->attempt($user->email, '10.3.0.1', 'right-pass-123')->assertOk()->assertJsonPath('data.token_type', 'Bearer');

        $wrong = $this->attempt($user->email, '10.3.0.1')->assertStatus(401);
        $unknown = $this->attempt('ghost@example.com', '10.3.0.1')->assertStatus(401);

        $this->assertSame($wrong->json(), $unknown->json());
    }

    public function test_deleting_the_account_shares_the_strict_limit(): void
    {
        $user = User::factory()->create(['password' => 'right-pass-123']);

        for ($i = 1; $i <= 10; $i++) {
            $this->actingAs($user, 'sanctum')
                ->deleteJson('/api/v1/me', ['password' => 'wrong-pass-123'])
                ->assertStatus(422);
        }

        $this->actingAs($user, 'sanctum')
            ->deleteJson('/api/v1/me', ['password' => 'right-pass-123'])
            ->assertStatus(429);

        $this->assertDatabaseHas('users', ['id' => $user->id]);
    }
}
