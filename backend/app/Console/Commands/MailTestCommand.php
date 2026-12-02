<?php

namespace App\Console\Commands;

use Illuminate\Console\Command;
use Illuminate\Support\Facades\Mail;
use Throwable;

class MailTestCommand extends Command
{
    protected $signature = 'mail:test {to : The address that gets the test message}';

    protected $description = 'Sends a test email, to check the mail settings on a server';

    public function handle(): int
    {
        $mailer = (string) config('mail.default');
        $from = (string) config('mail.from.address');

        $this->line("Mailer: {$mailer}, from: {$from}");

        if ($mailer === 'log' || $mailer === 'array') {
            $this->warn("The mailer is \"{$mailer}\": nothing is really sent. Set MAIL_MAILER=smtp in .env.");
        }

        try {
            Mail::raw(
                'Ini email percobaan dari Titik Bogor. Kalau kamu membacanya, pengaturan email sudah benar.',
                fn ($message) => $message->to((string) $this->argument('to'))->subject('Percobaan email Titik Bogor'),
            );
        } catch (Throwable $e) {
            $this->error('Sending failed: '.$e->getMessage());

            return self::FAILURE;
        }

        $this->info('Sent. Check the inbox (and the spam folder).');

        return self::SUCCESS;
    }
}
