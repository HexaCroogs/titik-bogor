<?php

namespace App\Notifications;

class RankImproved extends InboxNotification
{
    /**
     * @param  int  $rank  The new rank.
     * @param  int  $milestone  The group it reached: 1 (first place), 10 (top 10), 50 (top 50).
     */
    public function __construct(
        private readonly int $rank,
        private readonly int $milestone,
    ) {
        //
    }

    protected function payload(): array
    {
        $first = $this->milestone === 1;

        return [
            'kind' => 'rank',
            'title' => $first ? 'Kamu di puncak!' : "Masuk {$this->milestone} besar!",
            'body' => $first
                ? 'Kamu sekarang peringkat #1 di papan peringkat Titik Bogor.'
                : "Peringkatmu naik ke #{$this->rank}.",
            'rank' => $this->rank,
            'milestone' => $this->milestone,
        ];
    }
}
