<?php

namespace App\Console\Commands;

use App\Enums\Role;
use App\Models\User;
use Illuminate\Console\Command;
use Illuminate\Support\Str;

class SecurityCheck extends Command
{
    protected $signature = 'security:check';

    protected $description = 'Check the settings that must be right before the app goes live (run it on the server)';

    public function handle(): int
    {
        $checks = [
            $this->check('fail', 'APP_ENV is production', config('app.env') === 'production', 'It is "'.config('app.env').'". Set APP_ENV=production.'),
            $this->check('fail', 'APP_DEBUG is off', config('app.debug') === false, 'Debug mode shows code and passwords in error pages. Set APP_DEBUG=false.'),
            $this->check('fail', 'APP_URL uses https', Str::startsWith((string) config('app.url'), 'https://'), 'It is "'.config('app.url').'". Use the https address.'),
            $this->check('fail', 'Session cookies only over https', config('session.secure') === true, 'Set SESSION_SECURE_COOKIE=true (the admin panel signs in with a cookie).'),
            $this->check('fail', 'Queue is not "sync"', config('queue.default') !== 'sync', 'Pushes and announcements need a real queue and a worker.'),
            $this->check('fail', 'API tokens expire', config('sanctum.expiration') !== null, 'Set SANCTUM_EXPIRATION (minutes).'),
            $this->check('warn', 'Check-in radius is realistic', (int) config('checkin.radius_m') <= 150, 'CHECKIN_RADIUS_M is '.config('checkin.radius_m').' m. A big radius is only for testing from home.'),
            $this->check('warn', 'Log level is not "debug"', config('logging.channels.single.level') !== 'debug', 'Set LOG_LEVEL=warning, or the logs fill up and hold more than needed.'),
            $this->check('warn', 'No website may call the API', ! in_array('*', (array) config('cors.allowed_origins'), true), 'CORS allows every origin.'),
            $this->check('warn', 'There is an admin with a real email', $this->hasRealAdmin(), 'No admin account, or only ones with an example.* email address.'),
        ];

        $this->table(['', 'Check', 'Note'], array_map(fn (array $row) => [$row['mark'], $row['label'], $row['ok'] ? '' : $row['note']], $checks));

        $failed = count(array_filter($checks, fn (array $row) => ! $row['ok'] && $row['level'] === 'fail'));
        $warned = count(array_filter($checks, fn (array $row) => ! $row['ok'] && $row['level'] === 'warn'));

        if ($failed > 0) {
            $this->error("{$failed} setting(s) must be fixed before going live".($warned > 0 ? " ({$warned} more to look at)." : '.'));

            return self::FAILURE;
        }

        $this->info($warned > 0 ? "Ready, with {$warned} thing(s) to look at." : 'Ready: every check passed.');

        return self::SUCCESS;
    }

    /**
     * @return array{level: string, label: string, ok: bool, note: string, mark: string}
     */
    private function check(string $level, string $label, bool $ok, string $note): array
    {
        return [
            'level' => $level,
            'label' => $label,
            'ok' => $ok,
            'note' => $note,
            'mark' => $ok ? 'OK' : ($level === 'fail' ? 'FAIL' : 'WARN'),
        ];
    }

    private function hasRealAdmin(): bool
    {
        return User::query()
            ->where('role', Role::Admin->value)
            ->where('is_active', true)
            ->where('email', 'not ilike', '%@example.%')
            ->exists();
    }
}
