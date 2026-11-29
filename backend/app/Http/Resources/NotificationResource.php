<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;
use Illuminate\Notifications\DatabaseNotification;
use Illuminate\Support\Arr;

/**
 * @mixin DatabaseNotification
 */
class NotificationResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $data = $this->data;

        return [
            'id' => $this->id,
            'kind' => $data['kind'] ?? 'general',
            'title' => $data['title'] ?? '',
            'body' => $data['body'] ?? '',
            // What the app needs to open the right screen, such as cafe_id or badge_code.
            // Not called "data": a resource with that key is taken as already wrapped, and the
            // outer "data" of a single notification would be left out.
            'params' => (object) Arr::except($data, ['kind', 'title', 'body']),
            'read' => $this->read_at !== null,
            'read_at' => $this->read_at?->toIso8601String(),
            'created_at' => $this->created_at?->toIso8601String(),
        ];
    }
}
