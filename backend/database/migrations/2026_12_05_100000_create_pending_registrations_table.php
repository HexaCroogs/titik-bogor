<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        // Sign-ups wait here until the emailed code is entered. Only then is the account made,
        // so a made-up email never ends up as an account (and never holds on to a username).
        Schema::create('pending_registrations', function (Blueprint $table) {
            $table->id();
            $table->string('email')->unique();
            $table->string('name', 100);
            $table->string('username', 20);
            // Already hashed: the plain password is never stored, not even for a day.
            $table->string('password');
            $table->string('device_name', 100)->nullable();
            $table->timestampsTz();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('pending_registrations');
    }
};
