<?php

namespace App\Notifications;

use App\Notifications\Channels\PushChannel;
use Illuminate\Notifications\Notification;

/**
 * Everything that goes into the in-app inbox. Each one has a `kind`, a `title`
 * and a `body` (in Indonesian, as the app shows them), plus the details the app
 * needs to open the right screen, such as the cafe or the badge.
 */
abstract class InboxNotification extends Notification
{
    /**
     * @return array<string, mixed>
     */
    abstract protected function payload(): array;

    /**
     * The inbox always; the push only when it is switched on (see `config/push.php`).
     *
     * @return list<string>
     */
    public function via(object $notifiable): array
    {
        return ['database', PushChannel::class];
    }

    /**
     * @return array<string, mixed>
     */
    public function toDatabase(object $notifiable): array
    {
        return $this->payload();
    }
}
