<?php

namespace App\Providers;

use App\Models\Cafe;
use App\Models\User;
use App\Observers\CafeObserver;
use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Gate;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\ServiceProvider;
use Illuminate\Support\Str;

class AppServiceProvider extends ServiceProvider
{
    public function register(): void
    {
        //
    }

    public function boot(): void
    {
        // What admins do to cafes in the admin panel is written to the admin log.
        Cafe::observe(CafeObserver::class);

        // Admin-only actions: put `can:admin` on the route.
        Gate::define('admin', fn (User $user) => $user->isAdmin());

        // General API limit: 60 requests/minute per user (per IP for guests).
        RateLimiter::for('api', fn (Request $request) => Limit::perMinute(60)
            ->by($request->user('sanctum')?->id ?: $request->ip()));

        // Login and registration: 10 requests/minute per IP.
        RateLimiter::for('auth', fn (Request $request) => Limit::perMinute(10)
            ->by($request->ip()));

        // Login: 10 requests/minute per IP, and at most 20 per hour for one email address
        // however many IPs they come from. That stops one account from being guessed at
        // slowly from many places (the cost: someone can make a victim wait, not get in).
        RateLimiter::for('login', fn (Request $request) => [
            Limit::perMinute(10)->by('ip:'.$request->ip()),
            Limit::perHour(20)->by('email:'.Str::lower((string) $request->input('email'))),
        ]);

        // Route calculation uses a shared outside quota: 20 requests/minute per user.
        RateLimiter::for('routes', fn (Request $request) => Limit::perMinute(20)
            ->by($request->user('sanctum')?->id ?: $request->ip()));

        // Check-in attempts: 10 per minute per user.
        RateLimiter::for('checkins', fn (Request $request) => Limit::perMinute(10)
            ->by($request->user('sanctum')?->id ?: $request->ip()));
    }
}
