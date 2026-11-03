<?php

namespace App\Exceptions;

use App\Support\ApiError;
use Illuminate\Auth\AuthenticationException;
use Illuminate\Foundation\Configuration\Exceptions;
use Illuminate\Http\Request;
use Illuminate\Validation\ValidationException;
use Symfony\Component\HttpFoundation\Response;
use Symfony\Component\HttpKernel\Exception\HttpExceptionInterface;
use Throwable;

final class ApiExceptionHandler
{
    /** Error codes for plain HTTP errors, keyed by status. */
    private const HTTP_CODES = [
        401 => 'UNAUTHENTICATED',
        403 => 'FORBIDDEN',
        404 => 'NOT_FOUND',
        405 => 'METHOD_NOT_ALLOWED',
        409 => 'CONFLICT',
        422 => 'UNPROCESSABLE',
        429 => 'TOO_MANY_REQUESTS',
    ];

    public static function register(Exceptions $exceptions): void
    {
        $exceptions->render(function (ApiException $e, Request $request) {
            if (! self::isApi($request)) {
                return null;
            }

            return ApiError::response(
                $e->getMessage(),
                $e->errorCode(),
                $e->status(),
                details: $e->details(),
            );
        });

        $exceptions->render(function (ValidationException $e, Request $request) {
            if (! self::isApi($request)) {
                return null;
            }

            return ApiError::response(
                'The given data was invalid.',
                'VALIDATION_FAILED',
                422,
                errors: $e->errors(),
            );
        });

        $exceptions->render(function (AuthenticationException $e, Request $request) {
            if (! self::isApi($request)) {
                return null;
            }

            return ApiError::response('Unauthenticated.', 'UNAUTHENTICATED', 401);
        });

        $exceptions->render(function (HttpExceptionInterface $e, Request $request) {
            if (! self::isApi($request)) {
                return null;
            }

            $status = $e->getStatusCode();

            // Never echo framework messages for 404s: they can name internal models.
            $message = $status === 404
                ? 'Resource not found.'
                : ($e->getMessage() ?: (Response::$statusTexts[$status] ?? 'Request failed.'));

            return ApiError::response(
                $message,
                self::HTTP_CODES[$status] ?? 'HTTP_ERROR',
                $status,
                headers: $e->getHeaders(),
            );
        });

        // Last resort: hide internals unless debugging locally.
        $exceptions->render(function (Throwable $e, Request $request) {
            if (! self::isApi($request) || config('app.debug')) {
                return null;
            }

            return ApiError::response('Server error.', 'SERVER_ERROR', 500);
        });
    }

    private static function isApi(Request $request): bool
    {
        return $request->is('api/*');
    }
}
