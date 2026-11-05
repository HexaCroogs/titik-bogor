<?php

namespace App\Http\Resources;

use App\Models\Cafe;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @mixin Cafe
 */
class CafeResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'name' => $this->name,
            'category' => CategoryResource::make($this->whenLoaded('category')),
            'address' => $this->address,
            'latitude' => $this->latitude,
            'longitude' => $this->longitude,
            'rating_avg' => $this->rating_avg,
            'rating_count' => $this->rating_count,
            // Only present when the request included a location.
            'distance_m' => $this->when(
                isset($this->distance_m),
                fn () => (int) round($this->distance_m),
            ),
        ];
    }
}
