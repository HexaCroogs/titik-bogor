<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * The authenticated user's own account. Never use this for other people.
 *
 * @mixin \App\Models\User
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
            'role' => $this->role->value,
            'total_points' => $this->total_points,
            'total_checkins' => $this->total_checkins,
            'created_at' => $this->created_at?->toIso8601String(),
        ];
    }
}