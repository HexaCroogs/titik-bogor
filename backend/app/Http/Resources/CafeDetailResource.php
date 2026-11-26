<?php

namespace App\Http\Resources;

use App\Models\Cafe;
use App\Models\CheckIn;
use App\Models\Review;
use App\Support\CheckInDate;
use Illuminate\Http\Request;

/**
 * @mixin Cafe
 */
class CafeDetailResource extends CafeResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $userId = $request->user()->id;

        $myReview = Review::query()
            ->where('user_id', $userId)
            ->where('cafe_id', $this->id)
            ->with('user:id,username')
            ->first();

        return array_merge(parent::toArray($request), [
            'description' => $this->description,
            'phone' => $this->phone,
            'website' => $this->website,
            'opening_hours' => $this->opening_hours,
            // What the app needs to show the check-in button and the points box.
            'check_in' => [
                'radius_m' => (int) config('checkin.radius_m'),
                'points' => (int) config('checkin.points'),
                'checked_in_today' => CheckIn::query()
                    ->where('user_id', $userId)
                    ->where('cafe_id', $this->id)
                    ->where('check_in_date', CheckInDate::today())
                    ->exists(),
            ],
            // What the app needs for the review button: `can_review` is true once the
            // user has checked in here (they can then write or edit), and `my_review`
            // is their own review, or null.
            'review' => [
                'can_review' => CheckIn::query()
                    ->where('user_id', $userId)
                    ->where('cafe_id', $this->id)
                    ->exists(),
                'my_review' => $myReview === null ? null : ReviewResource::make($myReview)->resolve($request),
            ],
        ]);
    }
}
