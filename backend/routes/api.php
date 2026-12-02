<?php

use App\Http\Controllers\Api\V1\AuthController;
use App\Http\Controllers\Api\V1\BadgeController;
use App\Http\Controllers\Api\V1\CafeController;
use App\Http\Controllers\Api\V1\CafeRouteController;
use App\Http\Controllers\Api\V1\CategoryController;
use App\Http\Controllers\Api\V1\CheckInController;
use App\Http\Controllers\Api\V1\DeviceController;
use App\Http\Controllers\Api\V1\EmailVerificationController;
use App\Http\Controllers\Api\V1\HealthController;
use App\Http\Controllers\Api\V1\LeaderboardController;
use App\Http\Controllers\Api\V1\MeCheckInController;
use App\Http\Controllers\Api\V1\MeController;
use App\Http\Controllers\Api\V1\NotificationController;
use App\Http\Controllers\Api\V1\PasswordResetController;
use App\Http\Controllers\Api\V1\RegistrationController;
use App\Http\Controllers\Api\V1\ReviewController;
use App\Http\Middleware\RequireVerifiedEmail;
use App\Http\Middleware\TrackLastSeen;
use Illuminate\Support\Facades\Route;

// Public health check. Must never expose sensitive data.
Route::get('/health', HealthController::class);

Route::prefix('auth')->group(function () {
    // Signing up takes two steps: details + emailed code, then the code. The account is made
    // by the second step only.
    Route::post('/register', [RegistrationController::class, 'register'])->middleware('throttle:auth');
    Route::post('/register/confirm', [RegistrationController::class, 'confirm'])->middleware('throttle:10,1,register-confirm');
    Route::post('/register/resend', [RegistrationController::class, 'resend'])->middleware('throttle:3,1,register-resend');
    Route::post('/login', [AuthController::class, 'login'])->middleware('throttle:login');

    Route::post('/logout', [AuthController::class, 'logout'])->middleware('auth:sanctum');

    // "Forgot password": a code by email, then a new password. The last part of each limit is
    // a name, so these limits are not shared with other routes.
    Route::post('/password/forgot', [PasswordResetController::class, 'forgot'])->middleware('throttle:5,1,password-forgot');
    Route::post('/password/reset', [PasswordResetController::class, 'reset'])->middleware('throttle:10,1,password-reset');

    // Proving the email address works. Open to unverified users, of course.
    Route::middleware(['auth:sanctum', 'active'])->group(function () {
        Route::post('/email/resend', [EmailVerificationController::class, 'resend'])->middleware('throttle:3,1,email-resend');
        Route::post('/email/verify', [EmailVerificationController::class, 'verify'])->middleware('throttle:10,1,email-verify');
    });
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
            ->middleware([RequireVerifiedEmail::class, 'throttle:checkins']);
        Route::get('/{id}/reviews', [ReviewController::class, 'index'])->whereNumber('id');
        // Writing, editing and deleting reviews share one limit per user (see config/reviews.php).
        Route::post('/{id}/reviews', [ReviewController::class, 'store'])
            ->whereNumber('id')
            ->middleware([RequireVerifiedEmail::class, 'throttle:'.config('reviews.writes_per_minute').',1']);
    });

    Route::prefix('notifications')->group(function () {
        Route::get('/', [NotificationController::class, 'index']);
        Route::get('/unread-count', [NotificationController::class, 'unreadCount']);
        Route::post('/read-all', [NotificationController::class, 'readAll']);
        Route::post('/{id}/read', [NotificationController::class, 'read'])->whereUuid('id');
    });

    Route::put('/reviews/{id}', [ReviewController::class, 'update'])
        ->whereNumber('id')
        ->middleware([RequireVerifiedEmail::class, 'throttle:'.config('reviews.writes_per_minute').',1']);
    Route::delete('/reviews/{id}', [ReviewController::class, 'destroy'])
        ->whereNumber('id')
        ->middleware('throttle:'.config('reviews.writes_per_minute').',1');
});
