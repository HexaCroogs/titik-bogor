<?php

namespace App\Filament\Resources\Users\RelationManagers;

use App\Models\CheckIn;
use App\Services\Admin\UserAdmin;
use Filament\Actions\Action;
use Filament\Actions\BulkAction;
use Filament\Actions\BulkActionGroup;
use Filament\Notifications\Notification;
use Filament\Resources\RelationManagers\RelationManager;
use Filament\Tables\Columns\IconColumn;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Filters\TernaryFilter;
use Filament\Tables\Table;
use Illuminate\Support\Collection;

/**
 * A user's check-ins. Fake ones (a faked location, or a pattern that makes no sense)
 * are removed here, and the points they gave are taken back.
 */
class CheckInsRelationManager extends RelationManager
{
    protected static string $relationship = 'checkIns';

    protected static ?string $title = 'Check-ins';

    public function isReadOnly(): bool
    {
        return false;
    }

    public function table(Table $table): Table
    {
        return $table
            ->columns([
                TextColumn::make('checked_in_at')
                    ->label('When')
                    ->dateTime('d M Y, H:i')
                    ->timezone(config('admin.timezone'))
                    ->sortable(),
                TextColumn::make('cafe.name')
                    ->label('Cafe')
                    ->searchable(),
                TextColumn::make('points_awarded')
                    ->label('Points')
                    ->sortable(),
                TextColumn::make('distance_m')
                    ->label('Distance (m)')
                    ->numeric(decimalPlaces: 0)
                    ->sortable(),
                TextColumn::make('accuracy_m')
                    ->label('GPS accuracy (m)')
                    ->numeric(decimalPlaces: 0)
                    ->placeholder('-')
                    ->toggleable(),
                IconColumn::make('is_mock_location')
                    ->label('Mock location')
                    ->boolean()
                    ->trueColor('danger')
                    ->falseColor('gray'),
            ])
            ->filters([
                TernaryFilter::make('is_mock_location')
                    ->label('Mock location')
                    ->trueLabel('Flagged as mock')
                    ->falseLabel('Not flagged'),
            ])
            ->recordActions([
                Action::make('remove')
                    ->label('Remove')
                    ->icon('heroicon-o-trash')
                    ->color('danger')
                    ->requiresConfirmation()
                    ->modalHeading('Remove this check-in?')
                    ->modalDescription(fn (CheckIn $record): string => "The check-in is deleted and its {$record->points_awarded} points are taken back. The user can check in at this cafe again that day. Badges are kept.")
                    ->action(function (CheckIn $record) {
                        app(UserAdmin::class)->removeCheckIn($record);

                        Notification::make()->title('Check-in removed')->success()->send();
                    }),
            ])
            ->toolbarActions([
                BulkActionGroup::make([
                    BulkAction::make('removeSelected')
                        ->label('Remove selected')
                        ->icon('heroicon-o-trash')
                        ->color('danger')
                        ->requiresConfirmation()
                        ->modalHeading('Remove the selected check-ins?')
                        ->modalDescription('Each check-in is deleted and its points are taken back. Badges are kept.')
                        ->deselectRecordsAfterCompletion()
                        ->action(function (Collection $records) {
                            foreach ($records as $record) {
                                app(UserAdmin::class)->removeCheckIn($record);
                            }

                            Notification::make()->title($records->count().' check-ins removed')->success()->send();
                        }),
                ]),
            ])
            ->defaultSort('checked_in_at', 'desc')
            ->defaultPaginationPageOption(10);
    }
}
