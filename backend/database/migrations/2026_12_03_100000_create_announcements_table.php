<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('announcements', function (Blueprint $table) {
            $table->id();
            // The admin who sent it. If that account is deleted, the history stays.
            $table->foreignId('admin_id')->nullable()->constrained('users')->nullOnDelete();
            $table->string('title', 80);
            $table->string('body', 500);
            // When it was handed to the queue, and how many inboxes it has reached so far.
            $table->timestampTz('sent_at')->useCurrent()->index();
            $table->unsignedInteger('recipient_count')->default(0);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('announcements');
    }
};
