<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/**
 * Answers API requests in Indonesian. It is a global middleware (not only the `api` group)
 * so that errors for unknown routes and wrong methods are translated too.
 */
class SetApiLocale
{
    public function handle(Request $request, Closure $next): Response
    {
        if ($request->is('api/*')) {
            app()->setLocale((string) config('localization.api_locale'));
        }

        return $next($request);
    }
}
