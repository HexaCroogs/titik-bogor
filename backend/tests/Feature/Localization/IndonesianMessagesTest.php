<?php

namespace Tests\Feature\Localization;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class IndonesianMessagesTest extends TestCase
{
    use RefreshDatabase;

    public function test_register_errors_are_in_indonesian(): void
    {
        $this->postJson('/api/v1/auth/register', [])
            ->assertStatus(422)
            ->assertJsonPath('code', 'VALIDATION_FAILED')
            ->assertJsonPath('message', 'Data yang dikirim tidak valid.')
            ->assertJsonPath('errors.name.0', 'Nama wajib diisi.')
            ->assertJsonPath('errors.username.0', 'Username wajib diisi.')
            ->assertJsonPath('errors.email.0', 'Email wajib diisi.')
            ->assertJsonPath('errors.password.0', 'Password wajib diisi.');
    }

    public function test_a_taken_email_and_a_bad_username_have_their_own_messages(): void
    {
        User::factory()->create(['email' => 'ada@example.com', 'username' => 'sudah_ada']);

        $this->postJson('/api/v1/auth/register', [
            'name' => 'Budi',
            'username' => 'sudah_ada',
            'email' => 'ada@example.com',
            'password' => 'rahasia-123',
        ])
            ->assertStatus(422)
            ->assertJsonPath('errors.email.0', 'Email ini sudah terdaftar.')
            ->assertJsonPath('errors.username.0', 'Username ini sudah dipakai.');

        $this->postJson('/api/v1/auth/register', [
            'name' => 'Budi',
            'username' => 'Nama Salah!',
            'email' => 'budi@example.com',
            'password' => 'rahasia-123',
        ])
            ->assertStatus(422)
            ->assertJsonPath('errors.username.0', 'Username hanya boleh berisi huruf kecil, angka, dan garis bawah.');
    }

    public function test_password_rules_are_in_indonesian(): void
    {
        $this->postJson('/api/v1/auth/register', [
            'name' => 'Budi',
            'username' => 'budi_ngopi',
            'email' => 'budi@example.com',
            'password' => 'hurufsaja',
        ])
            ->assertStatus(422)
            ->assertJsonPath('errors.password.0', 'Password harus mengandung setidaknya satu angka.');

        $this->postJson('/api/v1/auth/register', [
            'name' => 'Budi',
            'username' => 'budi_ngopi',
            'email' => 'budi@example.com',
            'password' => 'a1',
        ])
            ->assertStatus(422)
            ->assertJsonPath('errors.password.0', 'Password minimal 8 karakter.');
    }

    public function test_a_wrong_login_and_a_disabled_account_are_in_indonesian(): void
    {
        User::factory()->create(['email' => 'budi@example.com', 'password' => 'rahasia-123']);
        User::factory()->create(['email' => 'mati@example.com', 'password' => 'rahasia-123', 'is_active' => false]);

        $this->postJson('/api/v1/auth/login', ['email' => 'budi@example.com', 'password' => 'salah-123'])
            ->assertStatus(401)
            ->assertExactJson(['message' => 'Email atau password salah.', 'code' => 'INVALID_CREDENTIALS']);

        $this->postJson('/api/v1/auth/login', ['email' => 'mati@example.com', 'password' => 'rahasia-123'])
            ->assertStatus(403)
            ->assertExactJson(['message' => 'Akun ini dinonaktifkan.', 'code' => 'ACCOUNT_DISABLED']);
    }

    public function test_query_errors_use_the_indonesian_field_names(): void
    {
        Sanctum::actingAs(User::factory()->create());

        $this->getJson('/api/v1/cafes?sort=distance')
            ->assertStatus(422)
            ->assertJsonPath('errors.lat.0', 'Latitude wajib diisi jika urutan adalah distance.');
    }

    public function test_plain_http_errors_are_in_indonesian(): void
    {
        $this->getJson('/api/v1/me')
            ->assertStatus(401)
            ->assertExactJson(['message' => 'Kamu belum masuk. Silakan masuk dulu.', 'code' => 'UNAUTHENTICATED']);

        Sanctum::actingAs(User::factory()->create());

        $this->getJson('/api/v1/tidak-ada')
            ->assertStatus(404)
            ->assertExactJson(['message' => 'Data tidak ditemukan.', 'code' => 'NOT_FOUND']);

        $this->postJson('/api/v1/health')
            ->assertStatus(405)
            ->assertJsonPath('message', 'Metode permintaan tidak diizinkan.')
            ->assertJsonPath('code', 'METHOD_NOT_ALLOWED');
    }

    public function test_the_rate_limit_message_is_in_indonesian(): void
    {
        for ($i = 1; $i <= 10; $i++) {
            $this->withServerVariables(['REMOTE_ADDR' => '10.9.0.1'])
                ->postJson('/api/v1/auth/login', ['email' => "x{$i}@example.com", 'password' => 'salah-123'])
                ->assertStatus(401);
        }

        $this->withServerVariables(['REMOTE_ADDR' => '10.9.0.1'])
            ->postJson('/api/v1/auth/login', ['email' => 'x11@example.com', 'password' => 'salah-123'])
            ->assertStatus(429)
            ->assertJsonPath('message', 'Terlalu banyak percobaan. Coba lagi nanti.')
            ->assertJsonPath('code', 'TOO_MANY_REQUESTS');
    }

    public function test_pages_outside_the_api_keep_the_normal_language(): void
    {
        $this->get('/')->assertOk();

        $this->assertSame(config('app.locale'), app()->getLocale());
    }
}
