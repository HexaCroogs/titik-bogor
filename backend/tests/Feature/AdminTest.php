<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Route;
use Tests\TestCase;

class AdminTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();

        // The convention for every future admin endpoint.
        Route::get('/api/v1/_admin-only', fn () => response()->json(['data' => 'ok']))
            ->middleware(['auth:sanctum', 'active', 'can:admin']);
    }

    public function test_guests_are_rejected(): void
    {
        $this->getJson('/api/v1/_admin-only')
            ->assertUnauthorized()
            ->assertJsonPath('code', 'UNAUTHENTICATED');
    }

    public function test_regular_users_are_forbidden(): void
    {
        $token = User::factory()->create()->createToken('test')->plainTextToken;

        $this->withToken($token)->getJson('/api/v1/_admin-only')
            ->assertForbidden()
            ->assertJsonPath('code', 'FORBIDDEN');
    }

    public function test_admins_get_through(): void
    {
        $token = User::factory()->admin()->create()->createToken('test')->plainTextToken;

        $this->withToken($token)->getJson('/api/v1/_admin-only')
            ->assertOk()
            ->assertExactJson(['data' => 'ok']);
    }

    public function test_disabled_admins_are_blocked(): void
    {
        $token = User::factory()->admin()->create(['is_active' => false])
            ->createToken('test')->plainTextToken;

        $this->withToken($token)->getJson('/api/v1/_admin-only')
            ->assertForbidden()
            ->assertJsonPath('code', 'ACCOUNT_DISABLED');
    }

    public function test_a_disabled_user_loses_access_even_with_an_old_token(): void
    {
        $user = User::factory()->create();
        $token = $user->createToken('test')->plainTextToken;

        $this->withToken($token)->getJson('/api/v1/me')->assertOk();

        $user->forceFill(['is_active' => false])->save();
        $this->app['auth']->forgetGuards();

        $this->withToken($token)->getJson('/api/v1/me')
            ->assertForbidden()
            ->assertJsonPath('code', 'ACCOUNT_DISABLED');
    }
}
