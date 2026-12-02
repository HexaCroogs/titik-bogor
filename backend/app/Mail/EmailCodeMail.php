<?php

namespace App\Mail;

use App\Services\Auth\EmailCodes;
use Illuminate\Bus\Queueable;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Mail\Mailable;
use Illuminate\Mail\Mailables\Content;
use Illuminate\Mail\Mailables\Envelope;
use Illuminate\Queue\SerializesModels;

/**
 * The email with a 6-digit code. It goes through the queue, so the request that asked for it
 * is not held up by the mail server (and a slow mail server cannot make sign-up fail).
 */
class EmailCodeMail extends Mailable implements ShouldQueue
{
    use Queueable, SerializesModels;

    public function __construct(
        public readonly string $purpose,
        public readonly string $code,
    ) {
        //
    }

    public function envelope(): Envelope
    {
        $subject = $this->purpose === EmailCodes::RESET
            ? "Kode reset password Titik Bogor: {$this->code}"
            : "Kode verifikasi Titik Bogor: {$this->code}";

        return new Envelope(subject: $subject);
    }

    public function content(): Content
    {
        return new Content(
            view: 'emails.code',
            text: 'emails.code-text',
            with: [
                'isReset' => $this->purpose === EmailCodes::RESET,
                'code' => $this->code,
                'minutes' => (int) config('verification.ttl_minutes'),
            ],
        );
    }
}
