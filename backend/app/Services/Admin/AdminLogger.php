<?php

namespace App\Services\Admin;

use App\Models\AdminLog;
use App\Models\User;
use Illuminate\Support\Facades\Log;
use Throwable;

/**
 * Writes what admins do to the admin log. It only logs when an admin is signed in to the
 * admin panel, so imports, seeders and the app's own work never end up in it. A failed
 * write is logged and swallowed: the log must never stop the action it describes.
 */
class AdminLogger
{
    /**
     * @param  array<string, mixed>  $changes  For example `['name' => ['from' => 'A', 'to' => 'B']]`.
     */
    public function record(
        string $action,
        string $subjectType,
        ?int $subjectId,
        ?string $label = null,
        array $changes = [],
        ?User $admin = null,
    ): ?AdminLog {
        try {
            $admin ??= $this->signedInAdmin();

            if ($admin === null) {
                return null;
            }

            $entry = new AdminLog;
            $entry->forceFill([
                'admin_id' => $admin->id,
                'admin_name' => $admin->username,
                'action' => $action,
                'subject_type' => $subjectType,
                'subject_id' => $subjectId,
                'subject_label' => $label,
                'changes' => $changes === [] ? null : $changes,
                'ip_address' => request()->ip(),
            ])->save();

            return $entry;
        } catch (Throwable $e) {
            Log::warning('Could not write the admin log', ['action' => $action, 'error' => $e->getMessage()]);

            return null;
        }
    }

    private function signedInAdmin(): ?User
    {
        $user = auth('web')->user();

        return $user instanceof User && $user->isAdmin() ? $user : null;
    }
}
