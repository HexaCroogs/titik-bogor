<?php

namespace App\Services\Admin;

use App\Models\Review;
use App\Services\Reviews\ReviewService;
use Illuminate\Support\Str;

/**
 * What an admin can do to a review. Hiding and deleting both update the cafe's rating, and
 * both end up in the admin log. Text is never edited: a review is the user's own words.
 */
class ReviewAdmin
{
    public function __construct(
        private readonly ReviewService $reviews,
        private readonly AdminLogger $log,
    ) {
        //
    }

    /** Takes the review off the cafe page and out of its rating. The author is not told. */
    public function hide(Review $review): void
    {
        if ($review->trashed() || $review->is_hidden) {
            return;
        }

        $this->reviews->setHidden($review, true);
        $this->record('review.hidden', $review);
    }

    public function unhide(Review $review): void
    {
        if ($review->trashed() || ! $review->is_hidden) {
            return;
        }

        $this->reviews->setHidden($review, false);
        $this->record('review.unhidden', $review);
    }

    /** Deletes the review. Its author can then write a new one for that cafe. */
    public function delete(Review $review): void
    {
        if ($review->trashed()) {
            return;
        }

        $this->reviews->delete($review);
        $this->record('review.deleted', $review);
    }

    private function record(string $action, Review $review): void
    {
        $review->loadMissing(['user:id,username', 'cafe:id,name']);

        $this->log->record(
            $action,
            'review',
            $review->id,
            ($review->user?->username ?? 'unknown').' on '.($review->cafe?->name ?? 'unknown'),
            [
                'rating' => $review->rating,
                'comment' => $review->comment === null ? null : Str::limit($review->comment, 100),
            ],
        );
    }
}
