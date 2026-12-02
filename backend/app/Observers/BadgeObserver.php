<?php

namespace App\Observers;

use App\Enums\BadgeCriteria;
use App\Models\Badge;
use App\Services\Admin\AdminLogger;

/**
 * Writes what an admin does to a badge in the admin panel to the admin log. Nobody else
 * changes badges while signed in as an admin, and the logger stays silent when no admin is
 * signed in (the seeder, for example).
 */
class BadgeObserver
{
    public function __construct(private readonly AdminLogger $log)
    {
        //
    }

    public function created(Badge $badge): void
    {
        $this->log->record('badge.created', 'badge', $badge->id, $badge->name, [
            'code' => $badge->code,
            'rule' => $badge->criteria_type->value.' >= '.$badge->criteria_value,
            'is_active' => $badge->is_active,
        ]);
    }

    public function updated(Badge $badge): void
    {
        $changes = [];

        foreach (array_keys($badge->getChanges()) as $field) {
            $changes[$field] = [
                'from' => $this->plain($badge->getOriginal($field)),
                'to' => $this->plain($badge->getAttribute($field)),
            ];
        }

        if ($changes === []) {
            return;
        }

        $this->log->record('badge.updated', 'badge', $badge->id, $badge->name, $changes);
    }

    private function plain(mixed $value): mixed
    {
        return $value instanceof BadgeCriteria ? $value->value : $value;
    }
}
