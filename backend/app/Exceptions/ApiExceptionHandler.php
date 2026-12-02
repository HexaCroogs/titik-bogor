<?php

namespace App\Exceptions;

use App\Support\ApiError;
use Illuminate\Auth\AuthenticationException;
use Illuminate\Foundation\Configuration\Exceptions;
use Illuminate\Http\Request;
use Illuminate\Validation\ValidationException;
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

    /**
     * What the user reads for plain HTTP errors, keyed by status. Framework messages
     * ("Too Many Attempts.", "This action is unauthorized.") are English and can name
     * internal things, so they are never echoed.
     */
    private const HTTP_MESSAGES = [
        401 => 'Kamu belum masuk. Silakan masuk dulu.',
        403 => 'Kamu tidak punya akses untuk ini.',
        404 => 'Data tidak ditemukan.',
        405 => 'Metode permintaan tidak diizinkan.',
        409 => 'Terjadi bentrok data. Coba lagi.',
        422 => 'Data yang dikirim tidak valid.',
        429 => 'Terlalu banyak percobaan. Coba lagi nanti.',
        500 => 'Terjadi kesalahan di server.',
        502 => 'Server sedang bermasalah. Coba lagi nanti.',
        503 => 'Layanan sedang tidak tersedia. Coba lagi nanti.',
        504 => 'Server terlalu lama menjawab. Coba lagi nanti.',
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
                self::HTTP_MESSAGES[422],
                'VALIDATION_FAILED',
                422,
                errors: $e->errors(),
            );
        });

        $exceptions->render(function (AuthenticationException $e, Request $request) {
            if (! self::isApi($request)) {
                return null;
            }

            return ApiError::response(self::HTTP_MESSAGES[401], 'UNAUTHENTICATED', 401);
        });

        $exceptions->render(function (HttpExceptionInterface $e, Request $request) {
            if (! self::isApi($request)) {
                return null;
            }

            $status = $e->getStatusCode();

            return ApiError::response(
                self::HTTP_MESSAGES[$status] ?? 'Permintaan tidak bisa diproses.',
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

            return ApiError::response(self::HTTP_MESSAGES[500], 'SERVER_ERROR', 500);
        });
    }

    private static function isApi(Request $request): bool
    {
        return $request->is('api/*');
    }
}
