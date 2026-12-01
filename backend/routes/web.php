<?php

use Illuminate\Support\Facades\Route;

// Nothing to see here: the app talks to /api/v1 and admins use /admin. The default Laravel
// welcome page is not shown, because it tells strangers which framework this runs on.
Route::get('/', fn () => response('Titik Bogor API', 200, ['Content-Type' => 'text/plain']));
