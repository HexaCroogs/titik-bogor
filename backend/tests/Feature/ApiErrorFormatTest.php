<?php

namespace Tests\Feature;

use App\Exceptions\ApiException;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;
use Tests\TestCase;

class ApiErrorFormatTest extends TestCase
{
    public function test_unknown_routes_use_the_error_envelope(): void
    {
        $this->getJson('/api/v1/does-not-exist')
            ->assertNotFound()
            ->assertExactJson(['message' => 'Data tidak ditemukan.', 'code' => 'NOT_FOUND']);
    }

    public function test_wrong_http_method_uses_the_error_envelope(): void
    {
        $this->postJson('/api/v1/health')
            ->assertStatus(405)
            ->assertJsonPath('code', 'METHOD_NOT_ALLOWED');
    }

    public function test_validation_errors_use_the_error_envelope(): void
    {
        Route::post('/api/v1/_validate', fn (Request $request) => $request->validate([
            'email' => ['required', 'email'],
        ]));

        $this->postJson('/api/v1/_validate', [])
            ->assertStatus(422)
            ->assertJsonPath('code', 'VALIDATION_FAILED')
            ->assertJsonValidationErrors('email');
    }

    public function test_unauthenticated_requests_use_the_error_envelope(): void
    {
        Route::get('/api/v1/_secret', fn () => 'secret')->middleware('auth:sanctum');

        $this->getJson('/api/v1/_secret')
            ->assertUnauthorized()
            ->assertExactJson(['message' => 'Kamu belum masuk. Silakan masuk dulu.', 'code' => 'UNAUTHENTICATED']);
    }

    public function test_forbidden_requests_use_the_error_envelope(): void
    {
        Route::get('/api/v1/_forbidden', fn () => abort(403));

        $this->getJson('/api/v1/_forbidden')
            ->assertForbidden()
            ->assertJsonPath('code', 'FORBIDDEN');
    }

    public function test_domain_errors_carry_a_code_and_details(): void
    {
        Route::get('/api/v1/_too-far', function () {
            throw new ApiException(
                'You are too far from this cafe.',
                'CHECKIN_OUT_OF_RANGE',
                422,
                ['distance_m' => 312, 'radius_m' => 100],
            );
        });

        $this->getJson('/api/v1/_too-far')
            ->assertStatus(422)
            ->assertExactJson([
                'message' => 'You are too far from this cafe.',
                'code' => 'CHECKIN_OUT_OF_RANGE',
                'details' => ['distance_m' => 312, 'radius_m' => 100],
            ]);
    }

    public function test_unexpected_errors_do_not_leak_internals_when_debug_is_off(): void
    {
        config(['app.debug' => false]);

        Route::get('/api/v1/_boom', fn () => throw new \RuntimeException('secret detail'));

        $response = $this->getJson('/api/v1/_boom');

        $response->assertStatus(500)
            ->assertExactJson(['message' => 'Terjadi kesalahan di server.', 'code' => 'SERVER_ERROR']);
        $this->assertStringNotContainsString('secret detail', $response->getContent());
    }
}
