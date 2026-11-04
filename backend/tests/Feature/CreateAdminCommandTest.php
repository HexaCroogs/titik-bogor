<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class CreateAdminCommandTest extends TestCase
{
    use RefreshDatabase;

    public function test_it_creates_an_admin(): void
    {
        $this->artisan('app:create-admin', [
            '--name' => 'Site Admin',
            '--username' => 'site_admin',
            '--email' => 'Admin@Example.com',
        ])
            ->expectsQuestion('Password', 'secret-pass-123')
            ->assertSuccessful();

        $admin = User::where('email', 'admin@example.com')->firstOrFail();

        $this->assertTrue($admin->isAdmin());
        $this->assertSame('site_admin', $admin->username);
    }

    public function test_it_rejects_a_weak_password(): void
    {
        $this->artisan('app:create-admin', [
            '--name' => 'Site Admin',
            '--username' => 'site_admin',
            '--email' => 'admin@example.com',
        ])
            ->expectsQuestion('Password', 'short')
            ->assertFailed();

        $this->assertDatabaseCount('users', 0);
    }

    public function test_it_rejects_a_duplicate_email(): void
    {
        User::factory()->create(['email' => 'admin@example.com']);

        $this->artisan('app:create-admin', [
            '--name' => 'Site Admin',
            '--username' => 'site_admin',
            '--email' => 'admin@example.com',
        ])
            ->expectsQuestion('Password', 'secret-pass-123')
            ->assertFailed();

        $this->assertDatabaseCount('users', 1);
    }
}
