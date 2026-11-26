<?php

namespace App\Http\Resources;

use App\Models\Review;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @mixin Review
 */
class ReviewResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'cafe_id' => $this->cafe_id,
            'rating' => $this->rating,
            'comment' => $this->comment,
            // The username only, like the leaderboard: never the name or the email.
            'user' => $this->whenLoaded('user', fn () => ['username' => $this->user->username]),
            'is_mine' => (int) $this->user_id === $request->user()?->id,
            'created_at' => $this->created_at?->toIso8601String(),
            'updated_at' => $this->updated_at?->toIso8601String(),
        ];
    }
}
