<?php

use App\Http\Controllers\Api\V1\AuthController;
use App\Http\Controllers\Api\V1\BadgeController;
use App\Http\Controllers\Api\V1\CafeController;
use App\Http\Controllers\Api\V1\CafeRouteController;
use App\Http\Controllers\Api\V1\CategoryController;
use App\Http\Controllers\Api\V1\CheckInController;
use App\Http\Controllers\Api\V1\DeviceController;
use App\Http\Controllers\Api\V1\HealthController;
use App\Http\Controllers\Api\V1\LeaderboardController;
use App\Http\Controllers\Api\V1\MeCheckInController;
use App\Http\Controllers\Api\V1\MeController;
use App\Http\Controllers\Api\V1\NotificationController;
use App\Http\Controllers\Api\V1\ReviewController;
use App\Http\Middleware\TrackLastSeen;
use Illuminate\Support\Facades\Route;

// Public health check. Must never expose sensitive data.
Route::get('/health', HealthController::class);

Route::prefix('auth')->group(function () {
    Route::post('/register', [AuthController::class, 'register'])->middleware('throttle:auth');
    Route::post('/login', [AuthController::class, 'login'])->middleware('throttle:login');

    Route::post('/logout', [AuthController::class, 'logout'])->middleware('auth:sanctum');
});

Route::middleware(['auth:sanctum', 'active', TrackLastSeen::class])->group(function () {
    Route::prefix('me')->group(function () {
        Route::get('/', [MeController::class, 'show']);
        Route::match(['put', 'patch'], '/', [MeController::class, 'update']);
        // Strict limit: this endpoint checks the current password too.
        Route::delete('/', [MeController::class, 'destroy'])->middleware('throttle:auth');

        // Strict limit: this endpoint checks the current password.
        Route::put('/password', [MeController::class, 'updatePassword'])->middleware('throttle:auth');

        Route::get('/check-ins', [MeCheckInController::class, 'index']);
        Route::post('/devices', [DeviceController::class, 'store']);
        Route::delete('/devices', [DeviceController::class, 'destroy']);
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
        Route::get('/{id}/reviews', [ReviewController::class, 'index'])->whereNumber('id');
        // Writing, editing and deleting reviews share one limit per user (see config/reviews.php).
        Route::post('/{id}/reviews', [ReviewController::class, 'store'])
            ->whereNumber('id')
            ->middleware('throttle:'.config('reviews.writes_per_minute').',1');
    });

    Route::prefix('notifications')->group(function () {
        Route::get('/', [NotificationController::class, 'index']);
        Route::get('/unread-count', [NotificationController::class, 'unreadCount']);
        Route::post('/read-all', [NotificationController::class, 'readAll']);
        Route::post('/{id}/read', [NotificationController::class, 'read'])->whereUuid('id');
    });

    Route::put('/reviews/{id}', [ReviewController::class, 'update'])
        ->whereNumber('id')
        ->middleware('throttle:'.config('reviews.writes_per_minute').',1');
    Route::delete('/reviews/{id}', [ReviewController::class, 'destroy'])
        ->whereNumber('id')
        ->middleware('throttle:'.config('reviews.writes_per_minute').',1');
});
