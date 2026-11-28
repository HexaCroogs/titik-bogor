<?php

namespace App\Http\Requests\Cafes;

use Illuminate\Foundation\Http\FormRequest;

class MapRequest extends FormRequest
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
            'category_id' => ['nullable', 'integer', 'exists:categories,id'],
            // west,south,east,north in decimal degrees.
            'bbox' => ['nullable', 'regex:/^-?\d+(\.\d+)?(,-?\d+(\.\d+)?){3}$/'],
            'q' => ['nullable', 'string', 'max:100'],
            'min_rating' => ['nullable', 'numeric', 'between:0,5'],
            'lat' => ['nullable', 'numeric', 'between:-90,90', 'required_with:lng,max_distance_m'],
            'lng' => ['nullable', 'numeric', 'between:-180,180', 'required_with:lat,max_distance_m'],
            'max_distance_m' => ['nullable', 'integer', 'min:1', 'max:100000'],
        ];
    }
}
