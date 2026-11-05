<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    public function up(): void
    {
        // Trigram indexes make "contains" searches (ILIKE '%text%') fast.
        DB::statement('CREATE EXTENSION IF NOT EXISTS pg_trgm');
        DB::statement('CREATE INDEX cafes_name_trgm ON cafes USING GIN (name gin_trgm_ops)');
        DB::statement('CREATE INDEX cafes_address_trgm ON cafes USING GIN (address gin_trgm_ops)');
    }

    public function down(): void
    {
        DB::statement('DROP INDEX IF EXISTS cafes_address_trgm');
        DB::statement('DROP INDEX IF EXISTS cafes_name_trgm');
    }
};
