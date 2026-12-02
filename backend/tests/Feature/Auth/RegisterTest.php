<?php

namespace Tests\Feature\Auth;

use App\Mail\EmailCodeMail;
use App\Models\EmailCode;
use App\Models\PendingRegistration;
use App\Models\User;
use App\Services\Auth\EmailCodes;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Mail;
use RuntimeException;
use Tests\TestCase;

class RegisterTest extends TestCase
{
    use RefreshDatabase;

    /** @return array<string, mixed> */
    private function payload(array $overrides = []): array
    {
        return [
            'name' => 'Fauzan',
            'username' => 'fauzan_dev',
            'email' => 'fauzan@example.com',
            'password' => 'secret-pass-123',
            ...$overrides,
        ];
    }

    /** The code that was emailed last, read from the queued email. */
    private function emailedCode(): string
    {
        $mails = Mail::queued(EmailCodeMail::class);

        $this->assertNotEmpty($mails, 'No code was emailed.');

        return $mails->last()->code;
    }

    private function wrongCode(string $code): string
    {
        return $code === '000000' ? '111111' : '000000';
    }

    public function test_registering_makes_no_account_and_emails_a_code(): void
    {
        Mail::fake();

        $this->postJson('/api/v1/auth/register', $this->payload())
            ->assertStatus(202)
            ->assertJsonPath('data.email', 'fauzan@example.com')
            ->assertJsonPath('data.resend_after_seconds', 60);

        $this->assertDatabaseCount('users', 0);
        $this->assertDatabaseHas('pending_registrations', ['email' => 'fauzan@example.com', 'username' => 'fauzan_dev']);

        Mail::assertQueued(EmailCodeMail::class, fn (EmailCodeMail $mail) => $mail->hasTo('fauzan@example.com')
            && $mail->purpose === EmailCodes::VERIFY
            && preg_match('/^\d{6}$/', $mail->code) === 1);
    }

    public function test_the_right_code_makes_a_verified_account_and_signs_in(): void
    {
        Mail::fake();

        $this->postJson('/api/v1/auth/register', $this->payload())->assertStatus(202);

        $response = $this->postJson('/api/v1/auth/register/confirm', [
            'email' => 'fauzan@example.com',
            'code' => $this->emailedCode(),
        ]);

        $response->assertCreated()
            ->assertJsonPath('data.token_type', 'Bearer')
            ->assertJsonPath('data.user.username', 'fauzan_dev')
            ->assertJsonPath('data.user.role', 'user')
            ->assertJsonPath('data.user.total_points', 0)
            ->assertJsonPath('data.user.email_verified', true);

        $this->assertNotEmpty($response->json('data.token'));

        $user = User::where('email', 'fauzan@example.com')->firstOrFail();
        $this->assertNotNull($user->email_verified_at);

        // The waiting sign-up and its code are used up.
        $this->assertDatabaseCount('pending_registrations', 0);
        $this->assertSame(0, EmailCode::count());

        // The token works.
        $this->withToken($response->json('data.token'))->getJson('/api/v1/me')->assertOk();
    }

    public function test_the_password_is_stored_hashed_and_still_works_for_login(): void
    {
        Mail::fake();

        $this->postJson('/api/v1/auth/register', $this->payload())->assertStatus(202);

        // Not even the waiting sign-up holds the plain password.
        $this->assertNotSame('secret-pass-123', PendingRegistration::firstOrFail()->password);

        $this->postJson('/api/v1/auth/register/confirm', [
            'email' => 'fauzan@example.com',
            'code' => $this->emailedCode(),
        ])->assertCreated();

        $user = User::where('email', 'fauzan@example.com')->firstOrFail();

        $this->assertNotSame('secret-pass-123', $user->password);
        $this->assertTrue(Hash::check('secret-pass-123', $user->password));

        $this->postJson('/api/v1/auth/login', ['email' => 'fauzan@example.com', 'password' => 'secret-pass-123'])
            ->assertOk();
    }

    public function test_username_and_email_are_stored_in_lowercase(): void
    {
        Mail::fake();

        $this->postJson('/api/v1/auth/register', $this->payload([
            'username' => 'Fauzan_Dev',
            'email' => 'Fauzan@Example.COM',
        ]))->assertStatus(202);

        $this->postJson('/api/v1/auth/register/confirm', [
            'email' => 'FAUZAN@example.com',
            'code' => $this->emailedCode(),
        ])->assertCreated();

        $this->assertDatabaseHas('users', ['username' => 'fauzan_dev', 'email' => 'fauzan@example.com']);
    }

    public function test_clients_cannot_choose_their_own_role(): void
    {
        Mail::fake();

        $this->postJson('/api/v1/auth/register', $this->payload(['role' => 'admin', 'is_active' => false]))
            ->assertStatus(202);

        $this->postJson('/api/v1/auth/register/confirm', [
            'email' => 'fauzan@example.com',
            'code' => $this->emailedCode(),
        ])->assertCreated()->assertJsonPath('data.user.role', 'user');

        $this->assertDatabaseHas('users', ['email' => 'fauzan@example.com', 'role' => 'user']);
    }

    public function test_the_details_are_checked_before_any_code_is_sent(): void
    {
        Mail::fake();
        User::factory()->create(['email' => 'ada@example.com', 'username' => 'ada_ngopi']);

        $this->postJson('/api/v1/auth/register', $this->payload(['email' => 'ada@example.com']))
            ->assertUnprocessable()
            ->assertJsonValidationErrors('email');

        $this->postJson('/api/v1/auth/register', $this->payload(['username' => 'ada_ngopi']))
            ->assertUnprocessable()
            ->assertJsonValidationErrors('username');

        $this->postJson('/api/v1/auth/register', $this->payload(['password' => 'short']))
            ->assertUnprocessable()
            ->assertJsonValidationErrors('password');

        $this->postJson('/api/v1/auth/register', $this->payload(['name' => '']))
            ->assertUnprocessable()
            ->assertJsonValidationErrors('name');

        $this->assertDatabaseCount('pending_registrations', 0);
        Mail::assertNothingQueued();
    }

    public function test_a_wrong_code_makes_no_account(): void
    {
        Mail::fake();

        $this->postJson('/api/v1/auth/register', $this->payload())->assertStatus(202);
        $code = $this->emailedCode();

        $this->postJson('/api/v1/auth/register/confirm', [
            'email' => 'fauzan@example.com',
            'code' => $this->wrongCode($code),
        ])->assertStatus(422)->assertJsonPath('code', 'INVALID_CODE');

        $this->assertDatabaseCount('users', 0);

        // The right code still works afterwards.
        $this->postJson('/api/v1/auth/register/confirm', ['email' => 'fauzan@example.com', 'code' => $code])
            ->assertCreated();
    }

    public function test_a_code_that_is_not_six_digits_is_a_validation_error(): void
    {
        $this->postJson('/api/v1/auth/register/confirm', ['email' => 'fauzan@example.com', 'code' => '12ab'])
            ->assertStatus(422)
            ->assertJsonPath('code', 'VALIDATION_FAILED');
    }

    public function test_confirming_without_a_waiting_sign_up_is_refused(): void
    {
        $this->postJson('/api/v1/auth/register/confirm', ['email' => 'nobody@example.com', 'code' => '123456'])
            ->assertStatus(422)
            ->assertJsonPath('code', 'INVALID_CODE');

        $this->assertDatabaseCount('users', 0);
    }

    public function test_a_code_runs_out(): void
    {
        Mail::fake();

        $this->postJson('/api/v1/auth/register', $this->payload())->assertStatus(202);
        $code = $this->emailedCode();

        $this->travel(16)->minutes();

        $this->postJson('/api/v1/auth/register/confirm', ['email' => 'fauzan@example.com', 'code' => $code])
            ->assertStatus(422)
            ->assertJsonPath('code', 'INVALID_CODE');

        $this->assertDatabaseCount('users', 0);
    }

    public function test_registering_again_replaces_the_waiting_details_and_keeps_the_sent_code(): void
    {
        Mail::fake();

        $this->postJson('/api/v1/auth/register', $this->payload())->assertStatus(202);
        $code = $this->emailedCode();

        // Changed their mind about the username, a moment later: no error, and no new code.
        $this->postJson('/api/v1/auth/register', $this->payload(['username' => 'fauzan_baru']))
            ->assertStatus(202);

        $this->assertDatabaseCount('pending_registrations', 1);
        Mail::assertQueuedCount(1);

        $this->postJson('/api/v1/auth/register/confirm', ['email' => 'fauzan@example.com', 'code' => $code])
            ->assertCreated()
            ->assertJsonPath('data.user.username', 'fauzan_baru');
    }

    public function test_registering_still_works_when_the_mail_server_is_down(): void
    {
        Mail::shouldReceive('to')->andThrow(new RuntimeException('connection refused'));

        $this->postJson('/api/v1/auth/register', $this->payload())->assertStatus(202);

        $this->assertDatabaseHas('pending_registrations', ['email' => 'fauzan@example.com']);
    }

    public function test_the_code_can_be_sent_again_after_a_minute(): void
    {
        Mail::fake();

        $this->postJson('/api/v1/auth/register', $this->payload())->assertStatus(202);

        // Too soon.
        $this->postJson('/api/v1/auth/register/resend', ['email' => 'fauzan@example.com'])
            ->assertStatus(429)
            ->assertJsonPath('code', 'CODE_COOLDOWN');

        $this->travel(61)->seconds();

        $this->postJson('/api/v1/auth/register/resend', ['email' => 'fauzan@example.com'])->assertNoContent();

        Mail::assertQueuedCount(2);

        $this->postJson('/api/v1/auth/register/confirm', [
            'email' => 'fauzan@example.com',
            'code' => $this->emailedCode(),
        ])->assertCreated();
    }

    public function test_resending_for_an_unknown_address_says_nothing_and_sends_nothing(): void
    {
        Mail::fake();

        $this->postJson('/api/v1/auth/register/resend', ['email' => 'nobody@example.com'])->assertNoContent();

        Mail::assertNothingQueued();
    }

    public function test_the_first_to_confirm_gets_the_username(): void
    {
        Mail::fake();

        $this->postJson('/api/v1/auth/register', $this->payload(['email' => 'a@example.com']))->assertStatus(202);
        $codeA = $this->emailedCode();

        // The same username is not taken yet, so a second person may wait for it too.
        $this->postJson('/api/v1/auth/register', $this->payload(['email' => 'b@example.com']))->assertStatus(202);
        $codeB = $this->emailedCode();

        $this->postJson('/api/v1/auth/register/confirm', ['email' => 'a@example.com', 'code' => $codeA])
            ->assertCreated();

        $this->postJson('/api/v1/auth/register/confirm', ['email' => 'b@example.com', 'code' => $codeB])
            ->assertStatus(409)
            ->assertJsonPath('code', 'REGISTRATION_CONFLICT');

        $this->assertDatabaseCount('users', 1);
        $this->assertDatabaseMissing('pending_registrations', ['email' => 'b@example.com']);
    }
}
