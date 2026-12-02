<?php

namespace Tests\Feature\Auth;

use App\Models\PendingRegistration;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class UnverifiedAccountsTest extends TestCase
{
    use RefreshDatabase;

    private function pending(string $email, \DateTimeInterface $createdAt): PendingRegistration
    {
        $pending = PendingRegistration::create([
            'email' => $email,
            'name' => 'Budi',
            'username' => 'budi_'.substr(md5($email), 0, 6),
            'password' => 'Secret-pass-123',
        ]);

        $pending->forceFill(['created_at' => $createdAt])->save();

        return $pending;
    }

    public function test_it_deletes_only_old_unverified_accounts(): void
    {
        $old = User::factory()->unverified()->create(['created_at' => now()->subDays(8)]);
        $recent = User::factory()->unverified()->create(['created_at' => now()->subDays(2)]);
        $verified = User::factory()->create(['created_at' => now()->subDays(30)]);
        $admin = User::factory()->admin()->unverified()->create(['created_at' => now()->subDays(30)]);

        $this->artisan('accounts:prune-unverified')->assertSuccessful();

        $this->assertDatabaseMissing('users', ['id' => $old->id]);
        $this->assertDatabaseHas('users', ['id' => $recent->id]);
        $this->assertDatabaseHas('users', ['id' => $verified->id]);
        $this->assertDatabaseHas('users', ['id' => $admin->id]);
    }

    public function test_it_forgets_sign_ups_that_waited_too_long(): void
    {
        $old = $this->pending('old@example.com', now()->subHours(25));
        $fresh = $this->pending('fresh@example.com', now()->subHours(2));

        $this->artisan('accounts:prune-unverified')->assertSuccessful();

        $this->assertDatabaseMissing('pending_registrations', ['id' => $old->id]);
        $this->assertDatabaseHas('pending_registrations', ['id' => $fresh->id]);
    }

    public function test_a_dry_run_deletes_nothing(): void
    {
        $old = User::factory()->unverified()->create(['created_at' => now()->subDays(8)]);
        $pending = $this->pending('old@example.com', now()->subHours(25));

        $this->artisan('accounts:prune-unverified --dry-run')
            ->expectsOutputToContain('1 pending sign-up(s) and 1 unverified account(s)')
            ->assertSuccessful();

        $this->assertDatabaseHas('users', ['id' => $old->id]);
        $this->assertDatabaseHas('pending_registrations', ['id' => $pending->id]);
    }

    public function test_the_number_of_days_can_be_changed_and_zero_means_all(): void
    {
        $user = User::factory()->unverified()->create(['created_at' => now()->subDays(2)]);
        $other = User::factory()->unverified()->create(['created_at' => now()->subMinutes(5)]);

        $this->artisan('accounts:prune-unverified --days=1')->assertSuccessful();

        $this->assertDatabaseMissing('users', ['id' => $user->id]);
        $this->assertDatabaseHas('users', ['id' => $other->id]);

        $this->artisan('accounts:prune-unverified --days=0')->assertSuccessful();

        $this->assertDatabaseMissing('users', ['id' => $other->id]);
    }

    public function test_sign_up_refuses_a_domain_that_cannot_receive_mail(): void
    {
        config(['verification.check_dns' => true]);

        // ".invalid" is reserved: it never resolves, with or without a network.
        $this->postJson('/api/v1/auth/register', [
            'name' => 'Budi',
            'username' => 'budi_ngopi',
            'email' => 'budi@no-such-domain.invalid',
            'password' => 'Secret-pass-123',
        ])->assertUnprocessable()->assertJsonValidationErrors('email');

        $this->assertDatabaseMissing('pending_registrations', ['email' => 'budi@no-such-domain.invalid']);
    }
}
