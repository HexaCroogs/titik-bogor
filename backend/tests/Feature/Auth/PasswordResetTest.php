<?php

namespace Tests\Feature\Auth;

use App\Mail\EmailCodeMail;
use App\Models\EmailCode;
use App\Models\User;
use App\Services\Auth\EmailCodes;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Mail;
use Tests\TestCase;

class PasswordResetTest extends TestCase
{
    use RefreshDatabase;

    private function emailedCode(): string
    {
        $mails = Mail::queued(EmailCodeMail::class);

        $this->assertNotEmpty($mails, 'No code was emailed.');

        return $mails->last()->code;
    }

    public function test_forgot_password_emails_a_reset_code(): void
    {
        Mail::fake();
        User::factory()->create(['email' => 'fauzan@example.com']);

        $this->postJson('/api/v1/auth/password/forgot', ['email' => ' Fauzan@Example.com '])->assertNoContent();

        Mail::assertQueued(EmailCodeMail::class, fn (EmailCodeMail $mail) => $mail->hasTo('fauzan@example.com')
            && $mail->purpose === EmailCodes::RESET);
    }

    public function test_the_answer_is_the_same_for_an_unknown_address(): void
    {
        Mail::fake();

        $this->postJson('/api/v1/auth/password/forgot', ['email' => 'nobody@example.com'])->assertNoContent();

        Mail::assertNothingQueued();
        $this->assertSame(0, EmailCode::count());
    }

    public function test_a_blocked_account_gets_no_code(): void
    {
        Mail::fake();
        User::factory()->create(['email' => 'blocked@example.com', 'is_active' => false]);

        $this->postJson('/api/v1/auth/password/forgot', ['email' => 'blocked@example.com'])->assertNoContent();

        Mail::assertNothingQueued();
    }

    public function test_asking_again_too_soon_looks_the_same_and_sends_nothing_new(): void
    {
        Mail::fake();
        User::factory()->create(['email' => 'fauzan@example.com']);

        $this->postJson('/api/v1/auth/password/forgot', ['email' => 'fauzan@example.com'])->assertNoContent();
        $this->postJson('/api/v1/auth/password/forgot', ['email' => 'fauzan@example.com'])->assertNoContent();

        Mail::assertQueued(EmailCodeMail::class, 1);
    }

    public function test_the_forgot_form_needs_a_valid_email(): void
    {
        $this->postJson('/api/v1/auth/password/forgot', ['email' => 'not-an-email'])
            ->assertStatus(422)
            ->assertJsonPath('code', 'VALIDATION_FAILED');
    }

    public function test_the_code_sets_a_new_password_and_signs_everything_out(): void
    {
        Mail::fake();
        $user = User::factory()->create(['email' => 'fauzan@example.com']);
        $oldToken = $user->createToken('phone')->plainTextToken;

        $this->postJson('/api/v1/auth/password/forgot', ['email' => 'fauzan@example.com'])->assertNoContent();

        $this->postJson('/api/v1/auth/password/reset', [
            'email' => 'fauzan@example.com',
            'code' => $this->emailedCode(),
            'password' => 'brand-new-pass-1',
        ])->assertNoContent();

        $this->assertSame(0, $user->tokens()->count());
        $this->assertSame(0, EmailCode::count());

        $this->postJson('/api/v1/auth/login', ['email' => 'fauzan@example.com', 'password' => 'brand-new-pass-1'])->assertOk();
        $this->postJson('/api/v1/auth/login', ['email' => 'fauzan@example.com', 'password' => 'password'])->assertUnauthorized();

        $this->withToken($oldToken)->getJson('/api/v1/me')->assertUnauthorized();
    }

    public function test_resetting_also_verifies_the_email(): void
    {
        Mail::fake();
        $user = User::factory()->unverified()->create(['email' => 'fauzan@example.com']);

        $this->postJson('/api/v1/auth/password/forgot', ['email' => 'fauzan@example.com'])->assertNoContent();
        $this->postJson('/api/v1/auth/password/reset', [
            'email' => 'fauzan@example.com',
            'code' => $this->emailedCode(),
            'password' => 'brand-new-pass-1',
        ])->assertNoContent();

        $this->assertNotNull($user->fresh()->email_verified_at);
    }

    public function test_a_wrong_code_and_an_unknown_address_are_refused_the_same_way(): void
    {
        Mail::fake();
        User::factory()->create(['email' => 'fauzan@example.com']);
        $this->postJson('/api/v1/auth/password/forgot', ['email' => 'fauzan@example.com'])->assertNoContent();
        $code = $this->emailedCode();
        $wrong = $code === '000000' ? '111111' : '000000';

        $this->postJson('/api/v1/auth/password/reset', ['email' => 'fauzan@example.com', 'code' => $wrong, 'password' => 'brand-new-pass-1'])
            ->assertStatus(422)
            ->assertJsonPath('code', 'INVALID_CODE');

        $this->postJson('/api/v1/auth/password/reset', ['email' => 'nobody@example.com', 'code' => $wrong, 'password' => 'brand-new-pass-1'])
            ->assertStatus(422)
            ->assertJsonPath('code', 'INVALID_CODE');
    }

    public function test_a_verification_code_cannot_reset_a_password(): void
    {
        Mail::fake();
        $user = User::factory()->unverified()->create(['email' => 'fauzan@example.com']);

        app(EmailCodes::class)->send($user->email, EmailCodes::VERIFY);

        $this->postJson('/api/v1/auth/password/reset', [
            'email' => 'fauzan@example.com',
            'code' => $this->emailedCode(),
            'password' => 'brand-new-pass-1',
        ])->assertStatus(422)->assertJsonPath('code', 'INVALID_CODE');
    }

    public function test_the_new_password_must_be_strong_enough_and_a_bad_try_keeps_the_code(): void
    {
        Mail::fake();
        User::factory()->create(['email' => 'fauzan@example.com']);
        $this->postJson('/api/v1/auth/password/forgot', ['email' => 'fauzan@example.com'])->assertNoContent();
        $code = $this->emailedCode();

        $this->postJson('/api/v1/auth/password/reset', ['email' => 'fauzan@example.com', 'code' => $code, 'password' => 'short'])
            ->assertStatus(422)
            ->assertJsonPath('code', 'VALIDATION_FAILED');

        // The code was not spent by the refused password.
        $this->postJson('/api/v1/auth/password/reset', ['email' => 'fauzan@example.com', 'code' => $code, 'password' => 'brand-new-pass-1'])
            ->assertNoContent();
    }

    public function test_a_blocked_account_cannot_reset_even_with_a_code(): void
    {
        Mail::fake();
        $user = User::factory()->create(['email' => 'fauzan@example.com']);
        app(EmailCodes::class)->send($user->email, EmailCodes::RESET);
        $code = $this->emailedCode();

        $user->forceFill(['is_active' => false])->save();

        $this->postJson('/api/v1/auth/password/reset', ['email' => 'fauzan@example.com', 'code' => $code, 'password' => 'brand-new-pass-1'])
            ->assertStatus(422)
            ->assertJsonPath('code', 'INVALID_CODE');
    }
}
