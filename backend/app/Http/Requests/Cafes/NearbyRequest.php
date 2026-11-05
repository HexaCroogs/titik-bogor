<?php

namespace App\Http\Requests\Cafes;

use Illuminate\Foundation\Http\FormRequest;

class NearbyRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    /**
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        return [
            'lat' => ['required', 'numeric', 'between:-90,90'],
            'lng' => ['required', 'numeric', 'between:-180,180'],
            'radius_m' => ['nullable', 'integer', 'between:1,'.config('discovery.nearby.max_radius_m')],
        ];
    }
}
