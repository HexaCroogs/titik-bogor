<?php

namespace App\Services\Auth;

use App\Exceptions\ApiException;
use App\Mail\EmailCodeMail;
use App\Models\EmailCode;
use Illuminate\Support\Facades\Mail;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\Str;

/**
 * Sends and checks the 6-digit codes behind "verify my email" and "forgot my password".
 *
 * Only a keyed hash of a code is stored. A code works once, for a few minutes, and dies after
 * a few wrong guesses; the number of codes per address per hour is limited too.
 */
class EmailCodes
{
    public const VERIFY = 'verify';

    public const RESET = 'reset';

    /**
     * Makes a new code for the address (replacing any older one) and emails it.
     *
     * @throws ApiException when a code was sent a moment ago, or too many were sent this hour
     */
    public function send(string $email, string $purpose): void
    {
        $email = $this->normalize($email);

        $this->forgetOldCodes();

        $existing = EmailCode::query()->where('email', $email)->where('purpose', $purpose)->first();
        $cooldown = (int) config('verification.resend_after_seconds');

        if ($existing !== null && $existing->created_at->gt(now()->subSeconds($cooldown))) {
            throw new ApiException('Tunggu sebentar sebelum meminta kode baru.', 'CODE_COOLDOWN', 429);
        }

        $limitKey = 'email-code:'.$purpose.':'.sha1($email);

        if (RateLimiter::tooManyAttempts($limitKey, (int) config('verification.max_codes_per_hour'))) {
            throw new ApiException('Terlalu banyak kode dikirim ke alamat ini. Coba lagi nanti.', 'TOO_MANY_CODES', 429);
        }

        RateLimiter::hit($limitKey, 3600);

        $code = str_pad((string) random_int(0, 999999), 6, '0', STR_PAD_LEFT);

        EmailCode::query()->upsert([[
            'email' => $email,
            'purpose' => $purpose,
            'code_hash' => $this->hash($email, $purpose, $code),
            'attempts' => 0,
            'expires_at' => now()->addMinutes((int) config('verification.ttl_minutes'))->toIso8601String(),
            'created_at' => now()->toIso8601String(),
        ]], ['email', 'purpose'], ['code_hash', 'attempts', 'expires_at', 'created_at']);

        Mail::to($email)->send(new EmailCodeMail($purpose, $code));
    }

    /** True when the code is right. A right code is used up; every try, right or wrong, counts. */
    public function check(string $email, string $purpose, string $code): bool
    {
        $email = $this->normalize($email);

        $row = EmailCode::query()->where('email', $email)->where('purpose', $purpose)->first();

        if ($row === null || $row->expires_at->isPast()) {
            return false;
        }

        // Count the try first, and only while tries are left, so parallel guesses cannot
        // squeeze past the limit.
        $counted = EmailCode::query()
            ->whereKey($row->id)
            ->where('attempts', '<', (int) config('verification.max_attempts'))
            ->increment('attempts');

        if ($counted === 0) {
            return false;
        }

        if (! hash_equals($row->code_hash, $this->hash($email, $purpose, $code))) {
            return false;
        }

        // Used up. If a parallel request used it first, this one fails.
        return EmailCode::query()->whereKey($row->id)->delete() === 1;
    }

    /** Removes the codes of an address, for example when its account is deleted. */
    public function forget(string $email): void
    {
        EmailCode::query()->where('email', $this->normalize($email))->delete();
    }

    private function hash(string $email, string $purpose, string $code): string
    {
        return hash_hmac('sha256', $email.'|'.$purpose.'|'.$code, (string) config('app.key'));
    }

    private function normalize(string $email): string
    {
        return Str::lower(trim($email));
    }

    /** Codes that ran out long ago are of no use to anybody. */
    private function forgetOldCodes(): void
    {
        EmailCode::query()->where('expires_at', '<', now()->subDay())->delete();
    }
}
