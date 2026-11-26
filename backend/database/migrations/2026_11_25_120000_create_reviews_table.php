<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('reviews', function (Blueprint $table) {
            $table->id();
            // Deleting an account deletes its reviews. Cafes are only ever
            // soft-deleted, so a cafe with reviews can never be hard-deleted.
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->foreignId('cafe_id')->constrained()->restrictOnDelete();

            $table->unsignedSmallInteger('rating');
            $table->string('comment', 500)->nullable();

            // Moderation: a hidden review stays in the table but is never shown or counted.
            $table->boolean('is_hidden')->default(false);

            $table->timestampsTz();
            $table->softDeletesTz();

            $table->index(['cafe_id', 'is_hidden', 'created_at']);
        });

        DB::statement('ALTER TABLE reviews ADD CONSTRAINT reviews_rating_between_1_and_5 CHECK (rating BETWEEN 1 AND 5)');

        // One live review per user and cafe, enforced by the database itself.
        // Deleted reviews are left out, so someone who deleted theirs can write a new one.
        DB::statement('CREATE UNIQUE INDEX reviews_one_per_user_and_cafe ON reviews (user_id, cafe_id) WHERE deleted_at IS NULL');
    }

    public function down(): void
    {
        Schema::dropIfExists('reviews');
    }
};
