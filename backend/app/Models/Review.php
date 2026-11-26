<?php

namespace App\Models;

use Database\Factories\ReviewFactory;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\SoftDeletes;

class Review extends Model
{
    /** @use HasFactory<ReviewFactory> */
    use HasFactory, SoftDeletes;

    /** Reviews are written by the review service only, never straight from request data. */
    protected $guarded = ['*'];

    protected function casts(): array
    {
        return [
            'rating' => 'integer',
            'is_hidden' => 'boolean',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    /** The cafe, even if an admin has deleted it since. */
    public function cafe(): BelongsTo
    {
        return $this->belongsTo(Cafe::class)->withTrashed();
    }

    /** Reviews people can see, and the only ones that count towards a rating or a badge. */
    public function scopeVisible(Builder $query): void
    {
        $query->where('reviews.is_hidden', false);
    }
}
