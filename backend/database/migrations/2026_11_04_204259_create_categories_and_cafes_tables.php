<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('categories', function (Blueprint $table) {
            $table->smallIncrements('id');
            $table->string('name')->unique();
            $table->string('slug')->unique();
            $table->unsignedSmallInteger('sort_order')->default(0);
        });

        Schema::create('cafes', function (Blueprint $table) {
            $table->id();
            $table->unsignedSmallInteger('category_id');
            $table->string('name', 150);
            $table->text('address')->nullable();
            $table->text('description')->nullable();
            $table->decimal('latitude', 10, 7);
            $table->decimal('longitude', 10, 7);
            $table->string('phone', 50)->nullable();
            $table->string('website', 500)->nullable();
            $table->text('opening_hours')->nullable();
            $table->decimal('rating_avg', 3, 2)->default(0);
            $table->unsignedInteger('rating_count')->default(0);
            $table->boolean('is_active')->default(true);

            // Where an imported row came from (e.g. OpenStreetMap "node" 123).
            // Admin-created cafes leave both empty.
            $table->string('source_type', 10)->nullable();
            $table->unsignedBigInteger('source_id')->nullable();

            $table->softDeletesTz();
            $table->timestampsTz();

            $table->foreign('category_id')->references('id')->on('categories')->restrictOnDelete();
            $table->unique(['source_type', 'source_id']);
            $table->index('category_id');
            $table->index('rating_avg');
        });

        // The PostGIS point is generated from latitude/longitude, so the two
        // can never disagree. Note PostGIS wants longitude first.
        DB::statement(<<<'SQL'
            ALTER TABLE cafes
            ADD COLUMN location geography(Point, 4326)
            GENERATED ALWAYS AS (
                ST_SetSRID(
                    ST_MakePoint(longitude::double precision, latitude::double precision),
                    4326
                )::geography
            ) STORED
        SQL);

        DB::statement('CREATE INDEX cafes_location_gist ON cafes USING GIST (location)');

        DB::statement('ALTER TABLE cafes ADD CONSTRAINT cafes_latitude_range CHECK (latitude BETWEEN -90 AND 90)');
        DB::statement('ALTER TABLE cafes ADD CONSTRAINT cafes_longitude_range CHECK (longitude BETWEEN -180 AND 180)');
        DB::statement('ALTER TABLE cafes ADD CONSTRAINT cafes_rating_avg_range CHECK (rating_avg BETWEEN 0 AND 5)');
    }

    public function down(): void
    {
        Schema::dropIfExists('cafes');
        Schema::dropIfExists('categories');
    }
};
