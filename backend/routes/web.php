<?php

use App\Http\Controllers\PrivacyPageController;
use Illuminate\Support\Facades\Route;

// The app talks to /api/v1 and admins use /admin. The default Laravel welcome page is not
// shown, because it tells strangers which framework this runs on.
Route::get('/', fn () => response('Titik Bogor API', 200, ['Content-Type' => 'text/plain']));

// Public privacy policy (the link for the Google Play listing).
Route::get('/privacy', PrivacyPageController::class)->name('privacy');
