<?php

namespace App\Console\Commands;

use App\Models\PendingRegistration;
use App\Models\User;
use App\Services\Users\AccountDeleter;
use Illuminate\Console\Command;
use Throwable;

class PruneUnverifiedAccounts extends Command
{
    protected $signature = 'accounts:prune-unverified
        {--days= : Delete accounts older than this many days (default: config verification.unverified_account_days; 0 means all of them)}
        {--dry-run : Only count them, delete nothing}';

    protected $description = 'Deletes sign-ups that never entered their code, and accounts whose email was never verified (admins are never touched)';

    public function handle(AccountDeleter $deleter): int
    {
        $dryRun = (bool) $this->option('dry-run');

        // Sign-ups that are still waiting for their code, long after the code ran out.
        $pending = PendingRegistration::query()
            ->where('created_at', '<', now()->subHours((int) config('verification.pending_registration_hours')));

        // Accounts from before sign-ups waited for their code: the email was never verified.
        $days = $this->option('days') !== null
            ? (int) $this->option('days')
            : (int) config('verification.unverified_account_days');

        $accounts = User::query()
            ->whereNull('email_verified_at')
            ->where('role', '!=', 'admin')
            ->where('created_at', '<=', now()->subDays($days));

        if ($dryRun) {
            $this->info("{$pending->count()} pending sign-up(s) and {$accounts->count()} unverified account(s) older than {$days} days would be deleted.");

            return self::SUCCESS;
        }

        $pendingDeleted = $pending->delete();
        $deleted = 0;
        $failed = 0;

        foreach ($accounts->lazyById(100) as $user) {
            try {
                $deleter->delete($user);
                $deleted++;
            } catch (Throwable $e) {
                // One bad account must not stop the others; the next run tries it again.
                report($e);
                $failed++;
            }
        }

        $this->info("Deleted {$pendingDeleted} pending sign-up(s) and {$deleted} unverified account(s) older than {$days} days.");

        if ($failed > 0) {
            $this->warn("{$failed} account(s) could not be deleted. See the log.");

            return self::FAILURE;
        }

        return self::SUCCESS;
    }
}
