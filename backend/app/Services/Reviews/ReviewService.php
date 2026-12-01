<?php

namespace App\Services\Reviews;

use App\Exceptions\ApiException;
use App\Models\Cafe;
use App\Models\CheckIn;
use App\Models\Review;
use App\Models\User;
use App\Services\Badges\BadgeService;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;

class ReviewService
{
    public function __construct(private readonly BadgeService $badges)
    {
        //
    }

    /**
     * Writes a new review, updates the cafe's rating and awards any badge it unlocks.
     *
     * Only people who checked in at the cafe can review it, and only once.
     */
    public function create(User $user, int $cafeId, int $rating, ?string $comment): ReviewOutcome
    {
        // Unknown and switched-off cafes answer 404, like the cafe detail does.
        $cafe = Cafe::query()->active()->select(['cafes.id'])->where('cafes.id', $cafeId)->firstOrFail();

        $hasCheckedIn = CheckIn::query()
            ->where('user_id', $user->id)
            ->where('cafe_id', $cafe->id)
            ->exists();

        if (! $hasCheckedIn) {
            throw new ApiException('Check in at this place before you review it.', 'REVIEW_REQUIRES_CHECK_IN', 403);
        }

        $this->failIfAlreadyReviewed($user, $cafe->id);

        try {
            [$review, $stats] = DB::transaction(function () use ($user, $cafe, $rating, $comment) {
                $review = new Review;
                $review->forceFill([
                    'user_id' => $user->id,
                    'cafe_id' => $cafe->id,
                    'rating' => $rating,
                    'comment' => $comment,
                ])->save();

                return [$review, $this->refreshRating($cafe->id)];
            });
        } catch (UniqueConstraintViolationException) {
            // Two requests at the same moment: the database let only one through.
            $this->failIfAlreadyReviewed($user, $cafe->id);

            throw new ApiException('You already reviewed this place.', 'REVIEW_ALREADY_EXISTS', 409);
        }

        return new ReviewOutcome(
            $review->load('user:id,username'),
            $stats['avg'],
            $stats['count'],
            $this->badges->evaluate($user),
        );
    }

    /** Changes the rating and text of a review, and updates the cafe's rating. */
    public function update(Review $review, int $rating, ?string $comment): ReviewOutcome
    {
        $stats = DB::transaction(function () use ($review, $rating, $comment) {
            $review->forceFill(['rating' => $rating, 'comment' => $comment])->save();

            return $this->refreshRating($review->cafe_id);
        });

        return new ReviewOutcome(
            $review->load('user:id,username'),
            $stats['avg'],
            $stats['count'],
            new Collection,
        );
    }

    /** Deletes a review (it stays in the table, marked as deleted) and updates the cafe's rating. */
    public function delete(Review $review): void
    {
        DB::transaction(function () use ($review) {
            $review->delete();

            $this->refreshRating($review->cafe_id);
        });
    }

    /**
     * Hides a review from everybody, or shows it again, and updates the cafe's rating.
     * Used by admins: a hidden review stays in the table but is never shown or counted.
     */
    public function setHidden(Review $review, bool $hidden): void
    {
        DB::transaction(function () use ($review, $hidden) {
            $review->forceFill(['is_hidden' => $hidden])->save();

            $this->refreshRating($review->cafe_id);
        });
    }

    /**
     * Removes every review of a user for good, for when the account is deleted,
     * and fixes the rating of each cafe they had reviewed. Call it inside the
     * transaction that deletes the account.
     */
    public function removeAllFor(User $user): void
    {
        $cafeIds = Review::withTrashed()->where('user_id', $user->id)->pluck('cafe_id')->unique();

        Review::withTrashed()->where('user_id', $user->id)->forceDelete();

        foreach ($cafeIds as $cafeId) {
            $this->refreshRating((int) $cafeId);
        }
    }

    private function failIfAlreadyReviewed(User $user, int $cafeId): void
    {
        $existingId = Review::query()->where('user_id', $user->id)->where('cafe_id', $cafeId)->value('id');

        if ($existingId !== null) {
            throw new ApiException(
                'You already reviewed this place. Edit your review instead.',
                'REVIEW_ALREADY_EXISTS',
                409,
                ['review_id' => (int) $existingId],
            );
        }
    }

    /**
     * Counts the visible reviews again and stores the average on the cafe.
     *
     * The cafe row is locked first, so two reviews written at the same moment
     * cannot overwrite each other's numbers. Call it inside a transaction.
     *
     * @return array{avg: float, count: int}
     */
    private function refreshRating(int $cafeId): array
    {
        DB::table('cafes')->where('id', $cafeId)->lockForUpdate()->value('id');

        $stats = Review::query()
            ->visible()
            ->where('cafe_id', $cafeId)
            ->selectRaw('COUNT(*) AS review_count, COALESCE(AVG(rating), 0) AS review_avg')
            ->first();

        $count = (int) $stats->review_count;
        $avg = round((float) $stats->review_avg, 2);

        DB::table('cafes')->where('id', $cafeId)->update(['rating_avg' => $avg, 'rating_count' => $count]);

        return ['avg' => $avg, 'count' => $count];
    }
}
