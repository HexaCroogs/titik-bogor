<?php

use App\Http\Controllers\Api\V1\AuthController;
use App\Http\Controllers\Api\V1\BadgeController;
use App\Http\Controllers\Api\V1\CafeController;
use App\Http\Controllers\Api\V1\CafeRouteController;
use App\Http\Controllers\Api\V1\CategoryController;
use App\Http\Controllers\Api\V1\CheckInController;
use App\Http\Controllers\Api\V1\HealthController;
use App\Http\Controllers\Api\V1\LeaderboardController;
use App\Http\Controllers\Api\V1\MeCheckInController;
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

Route::middleware(['auth:sanctum', 'active'])->group(function () {
    Route::prefix('me')->group(function () {
        Route::get('/', [MeController::class, 'show']);
        Route::match(['put', 'patch'], '/', [MeController::class, 'update']);
        Route::delete('/', [MeController::class, 'destroy']);

        // Strict limit: this endpoint checks the current password.
        Route::put('/password', [MeController::class, 'updatePassword'])->middleware('throttle:auth');

        Route::get('/check-ins', [MeCheckInController::class, 'index']);
    });

    Route::get('/categories', [CategoryController::class, 'index']);
    Route::get('/leaderboard', [LeaderboardController::class, 'index']);
    Route::get('/badges', [BadgeController::class, 'index']);

    Route::prefix('cafes')->group(function () {
        Route::get('/', [CafeController::class, 'index']);
        Route::get('/nearby', [CafeController::class, 'nearby']);
        Route::get('/map', [CafeController::class, 'map']);
        Route::get('/{id}', [CafeController::class, 'show'])->whereNumber('id');
        Route::get('/{id}/route', CafeRouteController::class)
            ->whereNumber('id')
            ->middleware('throttle:routes');
        Route::post('/{id}/check-ins', [CheckInController::class, 'store'])
            ->whereNumber('id')
            ->middleware('throttle:checkins');
    });
});
