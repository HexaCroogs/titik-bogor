<?php

namespace Tests\Feature\Security;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class SecurityHeadersTest extends TestCase
{
    use RefreshDatabase;

    public function test_every_answer_has_the_safe_headers(): void
    {
        foreach (['/api/v1/health', '/', '/admin/login'] as $path) {
            $this->get($path)
                ->assertHeader('X-Content-Type-Options', 'nosniff')
                ->assertHeader('X-Frame-Options', 'SAMEORIGIN')
                ->assertHeader('Referrer-Policy', 'strict-origin-when-cross-origin')
                ->assertHeaderMissing('Strict-Transport-Security');
        }
    }

    public function test_errors_have_them_too(): void
    {
        $this->getJson('/api/v1/me')
            ->assertUnauthorized()
            ->assertHeader('X-Content-Type-Options', 'nosniff');
    }

    public function test_https_is_pinned_only_in_production_over_https(): void
    {
        // Not in production: no header, even over https.
        $this->get('https://localhost/api/v1/health')->assertHeaderMissing('Strict-Transport-Security');

        $this->app['env'] = 'production';

        // In production, but over plain http: no header.
        $this->get('http://localhost/api/v1/health')->assertHeaderMissing('Strict-Transport-Security');

        $this->get('https://localhost/api/v1/health')
            ->assertHeader('Strict-Transport-Security', 'max-age=31536000; includeSubDomains');
    }

    public function test_the_home_page_does_not_show_the_framework_welcome_page(): void
    {
        $this->get('/')->assertOk()->assertSee('Titik Bogor API')->assertDontSee('Laravel');
    }
}
