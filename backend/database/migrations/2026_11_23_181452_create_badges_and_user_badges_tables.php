<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('badges', function (Blueprint $table) {
            $table->smallIncrements('id');
            $table->string('code', 40)->unique();
            $table->string('name', 60);
            $table->string('description', 160);
            $table->string('icon', 16);

            // What earns the badge: a kind of count, and the number to reach.
            $table->string('criteria_type', 30);
            $table->unsignedInteger('criteria_value');
            // Only for "check-ins in one category" badges.
            $table->unsignedSmallInteger('category_id')->nullable();

            $table->unsignedSmallInteger('sort_order')->default(0);
            $table->boolean('is_active')->default(true);

            // Badges are switched off, never deleted, so nobody loses an earned badge.
            $table->foreign('category_id')->references('id')->on('categories')->restrictOnDelete();
        });

        Schema::create('user_badges', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->unsignedSmallInteger('badge_id');
            $table->timestampTz('awarded_at');

            $table->foreign('badge_id')->references('id')->on('badges')->restrictOnDelete();
            // A badge can be earned only once.
            $table->unique(['user_id', 'badge_id']);
        });

        // Makes "who is ahead of whom" fast. It only covers people who can be ranked.
        DB::statement(<<<'SQL'
            CREATE INDEX users_leaderboard_index
            ON users (total_points DESC, points_reached_at ASC, total_checkins DESC, id ASC)
            WHERE is_active AND role = 'user' AND total_points > 0
        SQL);
    }

    public function down(): void
    {
        DB::statement('DROP INDEX IF EXISTS users_leaderboard_index');
        Schema::dropIfExists('user_badges');
        Schema::dropIfExists('badges');
    }
};
