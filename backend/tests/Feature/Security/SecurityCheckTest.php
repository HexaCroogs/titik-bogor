<?php

namespace Tests\Feature\Security;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class SecurityCheckTest extends TestCase
{
    use RefreshDatabase;

    /** Settings the way a safe production server has them. */
    private function productionSettings(array $override = []): void
    {
        config([
            'app.env' => 'production',
            'app.debug' => false,
            'app.url' => 'https://api.titikbogor.id',
            'session.secure' => true,
            'queue.default' => 'database',
            'sanctum.expiration' => 43200,
            'checkin.radius_m' => 100,
            'logging.channels.single.level' => 'warning',
            'cors.allowed_origins' => [],
            ...$override,
        ]);

        User::factory()->admin()->create(['email' => 'owner@titikbogor.id']);
    }

    public function test_a_safe_setup_passes(): void
    {
        $this->productionSettings();

        $this->artisan('security:check')
            ->expectsOutputToContain('Ready: every check passed.')
            ->assertExitCode(0);
    }

    public function test_the_local_setup_fails(): void
    {
        // The test environment: APP_ENV=testing, sync queue, http address.
        $this->artisan('security:check')
            ->expectsOutputToContain('must be fixed before going live')
            ->assertExitCode(1);
    }

    public function test_debug_mode_fails(): void
    {
        $this->productionSettings(['app.debug' => true]);

        $this->artisan('security:check')->assertExitCode(1);
    }

    public function test_a_plain_http_address_fails(): void
    {
        $this->productionSettings(['app.url' => 'http://api.titikbogor.id']);

        $this->artisan('security:check')->assertExitCode(1);
    }

    public function test_a_big_radius_only_warns(): void
    {
        $this->productionSettings(['checkin.radius_m' => 20000]);

        $this->artisan('security:check')
            ->expectsOutputToContain('Ready, with 1 thing(s) to look at.')
            ->assertExitCode(0);
    }

    public function test_open_cors_and_an_example_admin_only_warn(): void
    {
        $this->productionSettings(['cors.allowed_origins' => ['*']]);
        User::query()->update(['email' => 'admin@example.com']);

        $this->artisan('security:check')
            ->expectsOutputToContain('Ready, with 2 thing(s) to look at.')
            ->assertExitCode(0);
    }
}
