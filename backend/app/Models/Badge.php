<?php

namespace App\Models;

use App\Enums\BadgeCriteria;
use App\Observers\BadgeObserver;
use Illuminate\Database\Eloquent\Attributes\ObservedBy;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

// What admins do to badges in the admin panel is written to the admin log.
#[ObservedBy(BadgeObserver::class)]
class Badge extends Model
{
    public $timestamps = false;

    protected $fillable = [
        'code',
        'name',
        'description',
        'icon',
        'criteria_type',
        'criteria_value',
        'category_id',
        'sort_order',
        'is_active',
    ];

    protected function casts(): array
    {
        return [
            'criteria_type' => BadgeCriteria::class,
            'criteria_value' => 'integer',
            'sort_order' => 'integer',
            'is_active' => 'boolean',
        ];
    }

    public function scopeActive(Builder $query): void
    {
        $query->where('is_active', true);
    }

    /** Only for "check-ins in one category" badges. */
    public function category(): BelongsTo
    {
        return $this->belongsTo(Category::class);
    }

    public function userBadges(): HasMany
    {
        return $this->hasMany(UserBadge::class);
    }
}
