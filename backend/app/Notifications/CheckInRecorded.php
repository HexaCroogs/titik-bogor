<?php

namespace App\Notifications;

class CheckInRecorded extends InboxNotification
{
    public function __construct(
        private readonly int $cafeId,
        private readonly string $cafeName,
        private readonly int $points,
    ) {
        //
    }

    protected function payload(): array
    {
        return [
            'kind' => 'check_in',
            'title' => 'Check-in berhasil',
            'body' => "Kamu check-in di {$this->cafeName} dan dapat +{$this->points} poin.",
            'cafe_id' => $this->cafeId,
            'cafe_name' => $this->cafeName,
            'points' => $this->points,
        ];
    }
}
