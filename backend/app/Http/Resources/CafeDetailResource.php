<?php

namespace App\Http\Resources;

use App\Models\Cafe;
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
        return array_merge(parent::toArray($request), [
            'description' => $this->description,
            'phone' => $this->phone,
            'website' => $this->website,
            'opening_hours' => $this->opening_hours,
        ]);
    }
}
