<?php

namespace App\Http\Controllers;

use Illuminate\Contracts\View\View;

/**
 * The privacy policy as a public web page. Google Play asks for a link to one, and it has to
 * open without signing in. The text is the same as the in-app page (mobile/lib/features/about).
 */
class PrivacyPageController
{
    public function __invoke(): View
    {
        return view('privacy', [
            'contactEmail' => config('legal.contact_email'),
        ]);
    }
}
