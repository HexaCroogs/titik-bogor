<?php

namespace App\Jobs;

use App\Models\DeviceToken;
use App\Services\Push\FcmPushGateway;
use Illuminate\Bus\Queueable;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Bus\Dispatchable;
use Illuminate\Queue\InteractsWithQueue;
use Illuminate\Queue\SerializesModels;
use Illuminate\Support\Facades\Log;
use Throwable;

/**
 * Sends one notification as a push to every phone of a user. It runs on the queue,
 * so the check-in or the review that caused it never waits for Firebase.
 */
class SendPushNotification implements ShouldQueue
{
    use Dispatchable, InteractsWithQueue, Queueable, SerializesModels;

    /**
     * @param  array<string, string>  $data
     */
    public function __construct(
        public readonly int $userId,
        public readonly string $title,
        public readonly string $body,
        public readonly array $data = [],
    ) {
        //
    }

    public function handle(FcmPushGateway $gateway): void
    {
        $tokens = DeviceToken::query()->where('user_id', $this->userId)->pluck('token');

        foreach ($tokens as $token) {
            try {
                if (! $gateway->send($token, $this->title, $this->body, $this->data)) {
                    // Firebase does not know this phone any more, so stop sending to it.
                    DeviceToken::query()->where('token', $token)->delete();
                }
            } catch (Throwable $e) {
                // One phone failing must not stop the others, and retrying the whole job
                // would send the same push twice to the phones that already got it.
                Log::warning('Could not send a push notification', [
                    'user_id' => $this->userId,
                    'error' => $e->getMessage(),
                ]);
            }
        }
    }
}
