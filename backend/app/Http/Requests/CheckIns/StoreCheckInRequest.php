<?php

namespace App\Http\Requests\CheckIns;

use Illuminate\Foundation\Http\FormRequest;

class StoreCheckInRequest extends FormRequest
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
            // How precise the phone says the reading is, in meters.
            'accuracy' => ['nullable', 'numeric', 'min:0', 'max:100000'],
            // When the phone took the reading, e.g. 2026-11-10T03:00:00Z.
            'captured_at' => ['required', 'date'],
            // Android's "this location is mocked" flag. Advisory only.
            'is_mock' => ['nullable', 'boolean'],
        ];
    }
}
