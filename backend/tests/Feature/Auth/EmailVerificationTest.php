<?php

namespace Tests\Feature\Auth;

use App\Mail\EmailCodeMail;
use App\Models\EmailCode;
use App\Models\User;
use App\Services\Auth\EmailCodes;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Mail;
use RuntimeException;
use Tests\TestCase;

class EmailVerificationTest extends TestCase
{
    use RefreshDatabase;

    /** The code that was emailed last, read from the queued email. */
    private function emailedCode(): string
    {
        $mails = Mail::queued(EmailCodeMail::class);

        $this->assertNotEmpty($mails, 'No code was emailed.');

        return $mails->last()->code;
    }

    /** @return array<string, string> */
    private function registration(array $overrides = []): array
    {
        return [
            'name' => 'Fauzan',
            'username' => 'fauzan_ngopi',
            'email' => 'fauzan@example.com',
            'password' => 'secret-pass-123',
            ...$overrides,
        ];
    }

    public function test_registering_emails_a_code_and_starts_unverified(): void
    {
        Mail::fake();

        $this->postJson('/api/v1/auth/register', $this->registration())
            ->assertCreated()
            ->assertJsonPath('data.user.email_verified', false);

        $user = User::where('email', 'fauzan@example.com')->firstOrFail();
        $this->assertNull($user->email_verified_at);

        Mail::assertQueued(EmailCodeMail::class, fn (EmailCodeMail $mail) => $mail->hasTo('fauzan@example.com')
            && $mail->purpose === EmailCodes::VERIFY
            && preg_match('/^\d{6}$/', $mail->code) === 1);
    }

    public function test_registering_still_works_when_the_mail_server_is_down(): void
    {
        Mail::shouldReceive('to')->andThrow(new RuntimeException('connection refused'));

        $this->postJson('/api/v1/auth/register', $this->registration())->assertCreated();

        $this->assertDatabaseHas('users', ['email' => 'fauzan@example.com']);
    }

    public function test_the_right_code_verifies_the_email(): void
    {
        Mail::fake();
        $token = $this->postJson('/api/v1/auth/register', $this->registration())->json('data.token');

        $this->withToken($token)
            ->postJson('/api/v1/auth/email/verify', ['code' => $this->emailedCode()])
            ->assertOk()
            ->assertJsonPath('data.email_verified', true);

        $this->assertNotNull(User::where('email', 'fauzan@example.com')->firstOrFail()->email_verified_at);
        $this->assertSame(0, EmailCode::count());
    }

    public function test_a_wrong_code_is_refused_and_a_code_works_only_once(): void
    {
        Mail::fake();
        $token = $this->postJson('/api/v1/auth/register', $this->registration())->json('data.token');
        $code = $this->emailedCode();
        $wrong = $code === '000000' ? '111111' : '000000';

        $this->withToken($token)
            ->postJson('/api/v1/auth/email/verify', ['code' => $wrong])
            ->assertStatus(422)
            ->assertJsonPath('code', 'INVALID_CODE');

        $this->assertNull(User::where('email', 'fauzan@example.com')->firstOrFail()->email_verified_at);

        // A user who is already verified can send the same code again without trouble.
        $this->withToken($token)->postJson('/api/v1/auth/email/verify', ['code' => $code])->assertOk();
        $this->withToken($token)->postJson('/api/v1/auth/email/verify', ['code' => $code])->assertOk();
    }

    public function test_the_code_must_be_six_digits(): void
    {
        $user = User::factory()->unverified()->create();

        $this->actingAs($user, 'sanctum')
            ->postJson('/api/v1/auth/email/verify', ['code' => '12ab'])
            ->assertStatus(422)
            ->assertJsonPath('code', 'VALIDATION_FAILED');
    }

    public function test_verifying_needs_a_signed_in_user(): void
    {
        $this->postJson('/api/v1/auth/email/verify', ['code' => '123456'])->assertUnauthorized();
        $this->postJson('/api/v1/auth/email/resend')->assertUnauthorized();
    }

    public function test_a_code_can_be_asked_for_again_after_a_minute_and_the_old_one_dies(): void
    {
        Mail::fake();
        $user = User::factory()->unverified()->create();

        $this->actingAs($user, 'sanctum')->postJson('/api/v1/auth/email/resend')->assertNoContent();
        $first = $this->emailedCode();

        // Too soon.
        $this->actingAs($user, 'sanctum')
            ->postJson('/api/v1/auth/email/resend')
            ->assertStatus(429)
            ->assertJsonPath('code', 'CODE_COOLDOWN');

        $this->travel(61)->seconds();

        $this->actingAs($user, 'sanctum')->postJson('/api/v1/auth/email/resend')->assertNoContent();
        $second = $this->emailedCode();

        $this->assertCount(1, EmailCode::all());

        if ($first !== $second) {
            $this->actingAs($user, 'sanctum')
                ->postJson('/api/v1/auth/email/verify', ['code' => $first])
                ->assertStatus(422);
        }

        $this->actingAs($user, 'sanctum')
            ->postJson('/api/v1/auth/email/verify', ['code' => $second])
            ->assertOk();
    }

    public function test_resending_for_a_verified_user_sends_nothing(): void
    {
        Mail::fake();

        $this->actingAs(User::factory()->create(), 'sanctum')
            ->postJson('/api/v1/auth/email/resend')
            ->assertNoContent();

        Mail::assertNothingQueued();
    }

    public function test_a_code_dies_after_too_many_wrong_guesses(): void
    {
        Mail::fake();
        $codes = app(EmailCodes::class);

        $codes->send('a@example.com', EmailCodes::VERIFY);
        $code = $this->emailedCode();
        $wrong = $code === '000000' ? '111111' : '000000';

        foreach (range(1, 5) as $ignored) {
            $this->assertFalse($codes->check('a@example.com', EmailCodes::VERIFY, $wrong));
        }

        // Even the right code is no good now.
        $this->assertFalse($codes->check('a@example.com', EmailCodes::VERIFY, $code));
    }

    public function test_a_code_runs_out_after_fifteen_minutes(): void
    {
        Mail::fake();
        $codes = app(EmailCodes::class);

        $codes->send('a@example.com', EmailCodes::VERIFY);
        $code = $this->emailedCode();

        $this->travel(16)->minutes();

        $this->assertFalse($codes->check('a@example.com', EmailCodes::VERIFY, $code));
    }

    public function test_a_code_for_one_purpose_does_not_work_for_the_other(): void
    {
        Mail::fake();
        $codes = app(EmailCodes::class);

        $codes->send('a@example.com', EmailCodes::VERIFY);
        $code = $this->emailedCode();

        $this->assertFalse($codes->check('a@example.com', EmailCodes::RESET, $code));
        $this->assertTrue($codes->check('a@example.com', EmailCodes::VERIFY, $code));
    }

    public function test_the_code_is_not_stored_in_the_database(): void
    {
        Mail::fake();

        app(EmailCodes::class)->send('a@example.com', EmailCodes::VERIFY);
        $code = $this->emailedCode();

        $row = EmailCode::firstOrFail();
        $this->assertNotSame($code, $row->code_hash);
        $this->assertSame(64, strlen($row->code_hash));
    }

    public function test_only_five_codes_an_hour_are_sent_to_one_address(): void
    {
        Mail::fake();
        $codes = app(EmailCodes::class);

        foreach (range(1, 5) as $ignored) {
            $codes->send('a@example.com', EmailCodes::VERIFY);
            $this->travel(61)->seconds();
        }

        $this->expectExceptionMessage('Terlalu banyak kode');

        $codes->send('a@example.com', EmailCodes::VERIFY);
    }

    public function test_the_email_renders_with_the_code_in_it(): void
    {
        $verify = (new EmailCodeMail(EmailCodes::VERIFY, '482910'))->render();
        $reset = (new EmailCodeMail(EmailCodes::RESET, '135790'))->render();

        $this->assertStringContainsString('482910', $verify);
        $this->assertStringContainsString('memverifikasi', $verify);
        $this->assertStringContainsString('135790', $reset);
        $this->assertStringContainsString('reset password', $reset);
        $this->assertStringContainsString('15 menit', $reset);
    }

    public function test_the_profile_says_whether_the_email_is_verified(): void
    {
        $this->actingAs(User::factory()->unverified()->create(), 'sanctum')
            ->getJson('/api/v1/me')
            ->assertOk()
            ->assertJsonPath('data.email_verified', false);

        $this->actingAs(User::factory()->create(), 'sanctum')
            ->getJson('/api/v1/me')
            ->assertJsonPath('data.email_verified', true);
    }

    public function test_deleting_an_account_removes_its_codes(): void
    {
        Mail::fake();
        $user = User::factory()->unverified()->create(['email' => 'gone@example.com']);

        app(EmailCodes::class)->send('gone@example.com', EmailCodes::VERIFY);
        $this->assertSame(1, EmailCode::count());

        $this->actingAs($user, 'sanctum')
            ->deleteJson('/api/v1/me', ['password' => 'password'])
            ->assertNoContent();

        $this->assertSame(0, EmailCode::count());
    }
}
