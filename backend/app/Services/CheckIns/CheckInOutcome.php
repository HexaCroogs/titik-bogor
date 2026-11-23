<?php

namespace App\Services\CheckIns;

use App\Models\Badge;
use App\Models\CheckIn;
use Illuminate\Support\Collection;

/** What a successful check-in did: the visit, the rank change and the new badges. */
final class CheckInOutcome
{
    /**
     * @param  Collection<int, Badge>  $newBadges
     */
    public function __construct(
        public readonly CheckIn $checkIn,
        public readonly ?int $rankBefore,
        public readonly ?int $rankAfter,
        public readonly Collection $newBadges,
    ) {
        //
    }
}
