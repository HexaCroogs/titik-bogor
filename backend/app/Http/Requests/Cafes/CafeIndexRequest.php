<?php

namespace App\Http\Requests\Cafes;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class CafeIndexRequest extends FormRequest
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
            'q' => ['nullable', 'string', 'max:100'],
            'category_id' => ['nullable', 'integer', 'exists:categories,id'],
            'min_rating' => ['nullable', 'numeric', 'between:0,5'],
            'lat' => ['nullable', 'numeric', 'between:-90,90', 'required_with:lng,max_distance_m', 'required_if:sort,distance'],
            'lng' => ['nullable', 'numeric', 'between:-180,180', 'required_with:lat,max_distance_m', 'required_if:sort,distance'],
            'max_distance_m' => ['nullable', 'integer', 'min:1', 'max:100000'],
            'sort' => ['nullable', Rule::in(['distance', 'rating', 'name'])],
            'per_page' => ['nullable', 'integer', 'between:1,'.config('discovery.per_page.max')],
        ];
    }
}
