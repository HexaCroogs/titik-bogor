<?php

namespace App\Notifications;

class BadgeUnlocked extends InboxNotification
{
    public function __construct(
        private readonly string $code,
        private readonly string $name,
        private readonly string $description,
        private readonly string $icon,
    ) {
        //
    }

    protected function payload(): array
    {
        return [
            'kind' => 'badge',
            'title' => "Badge baru: {$this->name}",
            'body' => $this->description,
            'badge_code' => $this->code,
            'badge_icon' => $this->icon,
        ];
    }
}
