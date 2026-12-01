<?php

namespace App\Notifications;

class AnnouncementPosted extends InboxNotification
{
    /**
     * @param  int|null  $announcementId  Null for a test an admin sends to themselves.
     */
    public function __construct(
        private readonly ?int $announcementId,
        private readonly string $title,
        private readonly string $body,
    ) {
        //
    }

    protected function payload(): array
    {
        return [
            'kind' => 'announcement',
            'title' => $this->title,
            'body' => $this->body,
            ...($this->announcementId === null ? [] : ['announcement_id' => $this->announcementId]),
        ];
    }
}
