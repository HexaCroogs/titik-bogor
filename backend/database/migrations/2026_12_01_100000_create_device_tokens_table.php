<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('device_tokens', function (Blueprint $table) {
            $table->id();
            // A user's phones. Deleting the account deletes its tokens.
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();

            // The address Firebase gives a phone. One token is one phone, so it is
            // unique: when someone else signs in on that phone, the token moves to them.
            $table->string('token', 512)->unique();
            $table->string('platform', 20)->default('android');
            $table->timestampTz('last_seen_at')->nullable();
            $table->timestampsTz();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('device_tokens');
    }
};
