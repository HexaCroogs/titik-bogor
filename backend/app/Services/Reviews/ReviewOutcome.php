<?php

namespace App\Services\Reviews;

use App\Models\Badge;
use App\Models\Review;
use Illuminate\Support\Collection;

/**
 * What came out of saving a review: the review itself, the cafe's new rating,
 * and any badges it unlocked.
 */
final class ReviewOutcome
{
    /**
     * @param  Collection<int, Badge>  $newBadges
     */
    public function __construct(
        public readonly Review $review,
        public readonly float $ratingAvg,
        public readonly int $ratingCount,
        public readonly Collection $newBadges,
    ) {
        //
    }
}
