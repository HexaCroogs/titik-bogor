<?php

namespace App\Http\Resources;

use App\Models\User;
use App\Services\Leaderboard\LeaderboardService;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * The authenticated user's own account. Never use this for other people.
 *
 * @mixin User
 */
class MeResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'name' => $this->name,
            'username' => $this->username,
            'email' => $this->email,
            'email_verified' => $this->hasVerifiedEmail(),
            'role' => $this->role->value,
            'total_points' => $this->total_points,
            'total_checkins' => $this->total_checkins,
            // Null until the user has points (and always null for admins).
            'rank' => app(LeaderboardService::class)->rankOf($this->resource),
            'badges_count' => $this->userBadges()->count(),
            'created_at' => $this->created_at?->toIso8601String(),
        ];
    }
}
