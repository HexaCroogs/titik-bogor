<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\MorphTo;

/**
 * One line of the points ledger. Positive for points earned, negative for
 * points taken away.
 */
class PointTransaction extends Model
{
    /** The ledger is never edited, so there is no updated_at. */
    public const UPDATED_AT = null;

    protected $fillable = ['user_id', 'points', 'reason', 'reference_type', 'reference_id'];

    protected function casts(): array
    {
        return [
            'points' => 'integer',
            'created_at' => 'datetime',
        ];
    }

    public function reference(): MorphTo
    {
        return $this->morphTo();
    }
}
