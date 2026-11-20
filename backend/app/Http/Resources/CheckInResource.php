<?php

namespace App\Http\Resources;

use App\Models\CheckIn;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @mixin CheckIn
 */
class CheckInResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'cafe' => $this->whenLoaded('cafe', fn () => [
                'id' => $this->cafe->id,
                'name' => $this->cafe->name,
                'category' => $this->cafe->relationLoaded('category') && $this->cafe->category
                    ? CategoryResource::make($this->cafe->category)
                    : null,
            ]),
            'checked_in_at' => $this->checked_in_at->toIso8601String(),
            'check_in_date' => $this->check_in_date->toDateString(),
            'distance_m' => (int) round($this->distance_m),
            'points_awarded' => $this->points_awarded,
        ];
    }
}
