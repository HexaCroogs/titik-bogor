<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    /**
     * Switched off for now: the dataset has a single warmindo, and "lainnya"
     * is a catch-all, so neither makes a meaningful "master" badge yet.
     */
    private const SWITCHED_OFF = ['category_master_warmindo', 'category_master_lainnya'];

    public function up(): void
    {
        // Reviews exist now, so "Pengulas" can be earned.
        DB::table('badges')->where('code', 'reviewer')->update(['is_active' => true]);
        DB::table('badges')->whereIn('code', self::SWITCHED_OFF)->update(['is_active' => false]);
    }

    public function down(): void
    {
        DB::table('badges')->where('code', 'reviewer')->update(['is_active' => false]);
        DB::table('badges')->whereIn('code', self::SWITCHED_OFF)->update(['is_active' => true]);
    }
};
