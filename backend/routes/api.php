<?php

use App\Http\Controllers\Api\V1\AuthController;
use App\Http\Controllers\Api\V1\HealthController;
use App\Http\Controllers\Api\V1\MeController;
use Illuminate\Support\Facades\Route;

// Public health check. Must never expose sensitive data.
Route::get('/health', HealthController::class);

Route::prefix('auth')->group(function () {
    Route::middleware('throttle:auth')->group(function () {
        Route::post('/register', [AuthController::class, 'register']);
        Route::post('/login', [AuthController::class, 'login']);
    });

    Route::post('/logout', [AuthController::class, 'logout'])->middleware('auth:sanctum');
});

Route::middleware(['auth:sanctum', 'active'])->prefix('me')->group(function () {
    Route::get('/', [MeController::class, 'show']);
    Route::match(['put', 'patch'], '/', [MeController::class, 'update']);
    Route::delete('/', [MeController::class, 'destroy']);

    // Strict limit: this endpoint checks the current password.
    Route::put('/password', [MeController::class, 'updatePassword'])->middleware('throttle:auth');
});
