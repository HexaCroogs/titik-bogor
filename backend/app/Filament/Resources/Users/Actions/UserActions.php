<?php

namespace App\Filament\Resources\Users\Actions;

use App\Exceptions\AdminActionException;
use App\Filament\Resources\Users\UserResource;
use App\Models\User;
use App\Services\Admin\UserAdmin;
use Closure;
use Filament\Actions\Action;
use Filament\Notifications\Notification;
use Livewire\Component;

/**
 * The block, unblock and delete buttons, shared by the user table and the user page.
 * They are hidden for admin accounts, and the service refuses them too.
 */
class UserActions
{
    public static function block(): Action
    {
        return Action::make('block')
            ->label('Block')
            ->icon('heroicon-o-no-symbol')
            ->color('warning')
            ->requiresConfirmation()
            ->modalHeading('Block this user?')
            ->modalDescription('They are signed out on every device and cannot sign in until you unblock them. Their data stays, but they leave the leaderboard.')
            ->visible(fn (User $record): bool => $record->is_active && ! $record->isAdmin())
            ->action(fn (User $record) => self::run(fn () => app(UserAdmin::class)->block($record), 'User blocked'));
    }

    public static function unblock(): Action
    {
        return Action::make('unblock')
            ->label('Unblock')
            ->icon('heroicon-o-check-circle')
            ->color('success')
            ->requiresConfirmation()
            ->modalHeading('Unblock this user?')
            ->visible(fn (User $record): bool => ! $record->is_active && ! $record->isAdmin())
            ->action(fn (User $record) => self::run(fn () => app(UserAdmin::class)->unblock($record), 'User unblocked'));
    }

    /** @param  bool  $redirectToList  Set on the user page, whose record no longer exists afterwards. */
    public static function delete(bool $redirectToList = false): Action
    {
        return Action::make('delete')
            ->label('Delete account')
            ->icon('heroicon-o-trash')
            ->color('danger')
            ->requiresConfirmation()
            ->modalHeading('Delete this account?')
            ->modalDescription(fn (User $record): string => "This permanently deletes {$record->username}: the account, its check-ins, points, badges, reviews, notifications and devices. The rating of every cafe they reviewed is recalculated. This cannot be undone.")
            ->modalSubmitActionLabel('Delete for good')
            ->visible(fn (User $record): bool => ! $record->isAdmin())
            ->action(function (User $record, Component $livewire) use ($redirectToList) {
                $deleted = self::run(fn () => app(UserAdmin::class)->delete($record), 'Account deleted');

                if ($deleted && $redirectToList) {
                    $livewire->redirect(UserResource::getUrl('index'));
                }
            });
    }

    /** Runs the action and tells the admin how it went. Returns whether it worked. */
    public static function run(Closure $do, string $done): bool
    {
        try {
            $do();
        } catch (AdminActionException $e) {
            Notification::make()->title($e->getMessage())->danger()->send();

            return false;
        }

        Notification::make()->title($done)->success()->send();

        return true;
    }
}
