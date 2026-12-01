<?php

namespace App\Observers;

use App\Models\Cafe;
use App\Services\Admin\AdminLogger;
use Illuminate\Support\Str;

/**
 * Writes what admins do to cafes in the admin panel to the admin log.
 */
class CafeObserver
{
    /** Changes of these columns are not worth an entry. */
    private const IGNORED = ['updated_at', 'deleted_at'];

    public function __construct(private readonly AdminLogger $log)
    {
        //
    }

    public function created(Cafe $cafe): void
    {
        $this->log->record('cafe.created', 'cafe', $cafe->id, $cafe->name);
    }

    public function updated(Cafe $cafe): void
    {
        $changes = [];

        foreach ($cafe->getChanges() as $field => $to) {
            if (in_array($field, self::IGNORED, true)) {
                continue;
            }

            $changes[$field] = ['from' => $this->plain($cafe->getOriginal($field)), 'to' => $this->plain($to)];
        }

        if ($changes !== []) {
            $this->log->record('cafe.updated', 'cafe', $cafe->id, $cafe->name, $changes);
        }
    }

    /** Hidden from the app and kept in the database; it can be restored. */
    public function deleted(Cafe $cafe): void
    {
        if (! $cafe->isForceDeleting()) {
            $this->log->record('cafe.deleted', 'cafe', $cafe->id, $cafe->name);
        }
    }

    public function restored(Cafe $cafe): void
    {
        $this->log->record('cafe.restored', 'cafe', $cafe->id, $cafe->name);
    }

    public function forceDeleted(Cafe $cafe): void
    {
        $this->log->record('cafe.purged', 'cafe', $cafe->id, $cafe->name);
    }

    /** Long texts are cut, so one entry stays small. */
    private function plain(mixed $value): mixed
    {
        return is_string($value) ? Str::limit($value, 200) : $value;
    }
}
