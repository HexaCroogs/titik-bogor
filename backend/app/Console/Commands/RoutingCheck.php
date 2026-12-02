<?php

namespace App\Console\Commands;

use App\Services\Routing\RouteQuota;
use App\Services\Routing\RouteService;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\Log;

class RoutingCheck extends Command
{
    protected $signature = 'routing:check {--probe : Also ask the provider for one real test route}';

    protected $description = 'Shows how much of the routing provider quota is used, and optionally tests the provider';

    public function handle(RouteQuota $quota, RouteService $routes): int
    {
        $limit = (int) config('routing.limits.per_day');
        $used = $quota->usedToday();
        $healthy = true;

        $this->line("Routes asked from the provider today: {$used} of {$limit} allowed by our guard.");

        $provider = $quota->providerLimits();

        if ($provider !== null) {
            $this->line("The provider says {$provider['remaining']} requests are left (seen {$provider['at']}).");
        }

        if ($limit > 0 && $used / $limit >= (float) config('routing.limits.warn_at')) {
            $this->warn('Usage is high: most of the day\'s routing allowance is gone.');
            Log::warning('Routing usage is high', ['used' => $used, 'limit' => $limit]);
            $healthy = false;
        }

        if ($quota->isCoolingDown()) {
            $this->warn('Routing is paused because the provider refused a request recently.');
            $healthy = false;
        }

        if ($this->option('probe')) {
            if ($routes->probe()) {
                $this->info('The provider answered a test route.');
            } else {
                $this->error('The provider did not answer a test route. See the log for the reason.');
                $healthy = false;
            }
        }

        return $healthy ? self::SUCCESS : self::FAILURE;
    }
}
