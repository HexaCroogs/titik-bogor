<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('check_ins', function (Blueprint $table) {
            $table->id();
            // Deleting an account deletes its check-ins. Cafes are only ever
            // soft-deleted, so a cafe with check-ins can never be hard-deleted.
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->foreignId('cafe_id')->constrained()->restrictOnDelete();

            $table->timestampTz('checked_in_at');
            // The day the check-in counts for, in the Asia/Jakarta timezone.
            $table->date('check_in_date');

            // What the phone reported. Kept for audit; distance is computed by PostGIS.
            $table->decimal('user_latitude', 10, 7);
            $table->decimal('user_longitude', 10, 7);
            $table->decimal('distance_m', 8, 2);
            $table->decimal('accuracy_m', 8, 2)->nullable();
            $table->boolean('is_mock_location')->default(false);

            $table->unsignedSmallInteger('points_awarded');
            $table->timestampsTz();

            // One check-in per user, cafe and day, enforced by the database itself.
            $table->unique(['user_id', 'cafe_id', 'check_in_date']);
            $table->index('cafe_id');
        });

        // The submitted position as a PostGIS point, generated from the two numbers.
        DB::statement(<<<'SQL'
            ALTER TABLE check_ins
            ADD COLUMN user_location geography(Point, 4326)
            GENERATED ALWAYS AS (
                ST_SetSRID(
                    ST_MakePoint(user_longitude::double precision, user_latitude::double precision),
                    4326
                )::geography
            ) STORED
        SQL);

        DB::statement('CREATE INDEX check_ins_user_history_index ON check_ins (user_id, checked_in_at DESC)');
        DB::statement('ALTER TABLE check_ins ADD CONSTRAINT check_ins_points_not_negative CHECK (points_awarded >= 0)');

        // The points ledger: every change to a user's points is one row here.
        Schema::create('point_transactions', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->integer('points');
            $table->string('reason', 30);
            $table->nullableMorphs('reference');
            $table->timestampTz('created_at')->useCurrent();

            $table->index(['user_id', 'created_at']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('point_transactions');
        Schema::dropIfExists('check_ins');
    }
};
