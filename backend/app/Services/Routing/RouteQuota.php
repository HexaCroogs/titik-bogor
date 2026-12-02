<?php

namespace App\Services\Routing;

use Illuminate\Http\Client\Response;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Log;

/**
 * Keeps us inside the routing provider's free quota. The quota is shared by every user, so a
 * guard here protects everyone: each real provider request is counted per minute and per day,
 * and when we are over our own limit (a little under the provider's) we refuse before asking.
 *
 * The day is counted from midnight in the app's time zone. The provider counts a rolling 24
 * hours, so this is an estimate; the provider's own numbers (see providerLimits) are the truth.
 */
class RouteQuota
{
    private const COOLDOWN_KEY = 'routing:cooldown';

    private const PROVIDER_KEY = 'routing:provider-limits';

    /**
     * Counts one provider request. False means "not allowed": we are over a limit, or paused
     * after the provider refused us. Nothing is counted in that case.
     */
    public function reserve(): bool
    {
        if ($this->isCoolingDown()) {
            return false;
        }

        $minuteKey = $this->minuteKey();
        $dayKey = $this->dayKey();

        $minute = (int) Cache::get($minuteKey, 0);
        $day = (int) Cache::get($dayKey, 0);

        if ($minute >= (int) config('routing.limits.per_minute') || $day >= (int) config('routing.limits.per_day')) {
            Log::warning('Routing quota guard refused a request', ['this_minute' => $minute, 'today' => $day]);

            return false;
        }

        $this->increment($minuteKey, 120);
        $this->increment($dayKey, 172800);

        return true;
    }

    public function usedToday(): int
    {
        return (int) Cache::get($this->dayKey(), 0);
    }

    /** Stops all provider requests for a while after the provider refused one. */
    public function coolDown(int $status): void
    {
        $seconds = (int) config($status === 429
            ? 'routing.cooldown_seconds.rate_limited'
            : 'routing.cooldown_seconds.quota_exceeded');

        Cache::put(self::COOLDOWN_KEY, $status, $seconds);

        Log::warning('Routing is paused after the provider refused a request', ['status' => $status, 'seconds' => $seconds]);
    }

    public function isCoolingDown(): bool
    {
        return Cache::has(self::COOLDOWN_KEY);
    }

    /** Remembers the allowance the provider reports in its answer headers, when it sends them. */
    public function noteProviderLimits(Response $response): void
    {
        if (! $response->hasHeader('x-ratelimit-remaining')) {
            return;
        }

        Cache::put(self::PROVIDER_KEY, [
            'limit' => $response->hasHeader('x-ratelimit-limit') ? (int) $response->header('x-ratelimit-limit') : null,
            'remaining' => (int) $response->header('x-ratelimit-remaining'),
            'at' => now()->toIso8601String(),
        ], 86400);
    }

    /**
     * @return array{limit: int|null, remaining: int, at: string}|null
     */
    public function providerLimits(): ?array
    {
        $limits = Cache::get(self::PROVIDER_KEY);

        return is_array($limits) ? $limits : null;
    }

    private function increment(string $key, int $seconds): void
    {
        Cache::add($key, 0, $seconds);
        Cache::increment($key);
    }

    private function minuteKey(): string
    {
        return 'routing:usage:minute:'.now()->format('YmdHi');
    }

    private function dayKey(): string
    {
        return 'routing:usage:day:'.now()->format('Ymd');
    }
}
