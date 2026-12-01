<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Support\Str;

/**
 * One thing an admin did. Entries are written by `AdminLogger` and never changed.
 */
class AdminLog extends Model
{
    public $timestamps = false;

    protected $guarded = ['*'];

    protected function casts(): array
    {
        return [
            'changes' => 'array',
            'created_at' => 'datetime',
        ];
    }

    public function admin(): BelongsTo
    {
        return $this->belongsTo(User::class, 'admin_id');
    }

    /** The changes as one line, for example "name: A -> B; is_active: yes -> no". */
    public function summary(): string
    {
        $parts = [];

        // Not `$this->changes`: inside a model, that is Eloquent's own list of what the last
        // save changed, not our column of the same name.
        foreach ($this->getAttribute('changes') ?? [] as $field => $change) {
            $parts[] = is_array($change) && array_key_exists('from', $change)
                ? $field.': '.$this->show($change['from']).' -> '.$this->show($change['to'] ?? null)
                : $field.': '.$this->show($change);
        }

        return implode('; ', $parts);
    }

    private function show(mixed $value): string
    {
        return match (true) {
            $value === null => '-',
            is_bool($value) => $value ? 'yes' : 'no',
            is_scalar($value) => Str::limit((string) $value, 40),
            default => Str::limit((string) json_encode($value), 40),
        };
    }
}
