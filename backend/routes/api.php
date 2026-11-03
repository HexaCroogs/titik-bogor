<?php

use Illuminate\Support\Facades\Route;

// Public health check. Must never expose sensitive data.
Route::get('/health', function () {
    return response()->json([
        'data' => ['status' => 'ok'],
    ]);
});
