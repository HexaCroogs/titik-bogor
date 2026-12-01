<?php

namespace App\Notifications\Channels;

use App\Jobs\SendPushNotification;
use App\Notifications\InboxNotification;

/**
 * Sends an inbox notification as a push too, when push is switched on. The inbox
 * keeps every notification either way: the push is only a nudge.
 */
class PushChannel
{
    public function send(object $notifiable, InboxNotification $notification): void
    {
        if (! config('push.enabled')) {
            return;
        }

        $payload = $notification->toDatabase($notifiable);

        SendPushNotification::dispatch(
            $notifiable->getKey(),
            (string) $payload['title'],
            (string) $payload['body'],
            $this->dataFor($notification, $payload),
        );
    }

    /**
     * What the app gets besides the text, so it can open the right screen. Firebase
     * only accepts strings here.
     *
     * @param  array<string, mixed>  $payload
     * @return array<string, string>
     */
    private function dataFor(InboxNotification $notification, array $payload): array
    {
        $data = ['notification_id' => (string) $notification->id];

        foreach ($payload as $key => $value) {
            if (in_array($key, ['title', 'body'], true) || ! is_scalar($value)) {
                continue;
            }

            $data[$key] = (string) $value;
        }

        return $data;
    }
}
