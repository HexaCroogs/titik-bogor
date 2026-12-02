<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('email_codes', function (Blueprint $table) {
            $table->id();
            $table->string('email');
            // "verify" (confirm an email address) or "reset" (forgotten password).
            $table->string('purpose', 20);
            // Never the code itself: only a keyed hash of it.
            $table->string('code_hash', 64);
            $table->unsignedSmallInteger('attempts')->default(0);
            $table->timestampTz('expires_at');
            $table->timestampTz('created_at');

            // One live code per address and purpose; a new one replaces the old one.
            $table->unique(['email', 'purpose']);
        });

        // Accounts made before email verification existed count as verified, so nobody who
        // already plays is locked out of check-ins. Only new accounts need to prove their email.
        DB::table('users')->whereNull('email_verified_at')->update(['email_verified_at' => now()]);
    }

    public function down(): void
    {
        Schema::dropIfExists('email_codes');
    }
};
