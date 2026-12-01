<?php

namespace App\Filament\Resources\Users\RelationManagers;

use App\Models\UserBadge;
use App\Services\Admin\UserAdmin;
use Filament\Actions\Action;
use Filament\Notifications\Notification;
use Filament\Resources\RelationManagers\RelationManager;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Table;

/**
 * The badges a user has. Badges are never lost by themselves, so an admin takes one back
 * here when it was earned with fake check-ins.
 */
class BadgesRelationManager extends RelationManager
{
    protected static string $relationship = 'userBadges';

    protected static ?string $title = 'Badges';

    public function isReadOnly(): bool
    {
        return false;
    }

    public function table(Table $table): Table
    {
        return $table
            ->columns([
                TextColumn::make('badge.name')
                    ->label('Badge'),
                TextColumn::make('badge.description')
                    ->label('How to earn it'),
                TextColumn::make('awarded_at')
                    ->label('Earned')
                    ->dateTime('d M Y, H:i')
                    ->timezone(config('admin.timezone'))
                    ->sortable(),
            ])
            ->recordActions([
                Action::make('revoke')
                    ->label('Take back')
                    ->icon('heroicon-o-x-circle')
                    ->color('danger')
                    ->requiresConfirmation()
                    ->modalHeading('Take this badge back?')
                    ->modalDescription('If the user still qualifies, they get it again at their next check-in or review. Use this for badges earned with fake check-ins, after removing those.')
                    ->action(function (UserBadge $record) {
                        app(UserAdmin::class)->revokeBadge($record);

                        Notification::make()->title('Badge taken back')->success()->send();
                    }),
            ])
            ->defaultSort('awarded_at', 'desc');
    }
}
