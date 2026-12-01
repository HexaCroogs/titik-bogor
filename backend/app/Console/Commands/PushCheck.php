<?php

namespace App\Console\Commands;

use Illuminate\Console\Command;
use Kreait\Firebase\Contract\Messaging;
use Kreait\Firebase\Messaging\CloudMessage;
use Kreait\Firebase\Messaging\Notification;
use Throwable;

class PushCheck extends Command
{
    protected $signature = 'push:check';

    protected $description = 'Check that the Firebase credentials work, without sending a real notification';

    public function handle(): int
    {
        $this->line('Push is '.(config('push.enabled') ? 'ON.' : 'OFF (set PUSH_ENABLED=true in .env to turn it on).'));

        // A "validate only" message is checked by Firebase and never delivered. With a
        // made-up token, working credentials answer that the TOKEN is not valid; broken
        // credentials answer with a problem about the project or the key instead.
        try {
            app(Messaging::class)->send(
                CloudMessage::new()
                    ->withNotification(Notification::create('Check', 'Check'))
                    ->toToken('titik-bogor-check-token-that-does-not-exist'),
                true,
            );

            $this->info('Firebase accepted the message.');
        } catch (Throwable $e) {
            $this->line(class_basename($e).': '.$e->getMessage());
            $this->newLine();
            $this->line('If this says the registration token is not valid, the credentials work.');
            $this->line('Anything about the project, the key or authentication means they do not.');
        }

        return self::SUCCESS;
    }
}
