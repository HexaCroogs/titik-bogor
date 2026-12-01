<?php

namespace Tests\Feature\Security;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class CorsTest extends TestCase
{
    use RefreshDatabase;

    private function preflight(string $origin)
    {
        return $this->call('OPTIONS', '/api/v1/auth/login', [], [], [], [
            'HTTP_ORIGIN' => $origin,
            'HTTP_ACCESS_CONTROL_REQUEST_METHOD' => 'POST',
            'HTTP_ACCESS_CONTROL_REQUEST_HEADERS' => 'content-type',
        ]);
    }

    public function test_no_website_may_call_the_api_by_default(): void
    {
        $this->assertSame([], config('cors.allowed_origins'));

        $this->preflight('https://evil.example')->assertHeaderMissing('Access-Control-Allow-Origin');
    }

    public function test_a_listed_website_may(): void
    {
        config(['cors.allowed_origins' => ['https://app.example']]);

        $this->preflight('https://app.example')->assertHeader('Access-Control-Allow-Origin', 'https://app.example');
        // With one listed origin the library always names that one; the browser then refuses
        // any other site. What matters is that the other site is never the one named.
        $evil = $this->preflight('https://evil.example');

        $this->assertNotSame('https://evil.example', $evil->headers->get('Access-Control-Allow-Origin'));
    }
}
