<?php

namespace Tests\Feature\Pages;

use Tests\TestCase;

class PrivacyPageTest extends TestCase
{
    public function test_the_privacy_page_opens_without_signing_in(): void
    {
        $this->get('/privacy')
            ->assertOk()
            ->assertSee('Kebijakan privasi')
            ->assertSee('lang="id"', false)
            ->assertHeader('X-Content-Type-Options', 'nosniff');
    }

    public function test_it_shows_the_contact_email_when_one_is_set(): void
    {
        config(['legal.contact_email' => 'halo@titikbogor.id']);

        $this->get('/privacy')
            ->assertSee('Ada pertanyaan tentang datamu?')
            ->assertSee('mailto:halo@titikbogor.id', false);
    }

    public function test_it_leaves_the_contact_line_out_without_an_email(): void
    {
        config(['legal.contact_email' => null]);

        $this->get('/privacy')->assertDontSee('Ada pertanyaan tentang datamu?');
    }

    public function test_the_contact_email_cannot_inject_html(): void
    {
        config(['legal.contact_email' => '"><script>alert(1)</script>']);

        $this->get('/privacy')->assertDontSee('<script>alert(1)</script>', false);
    }
}
