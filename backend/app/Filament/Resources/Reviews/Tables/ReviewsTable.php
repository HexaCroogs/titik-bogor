<?php

namespace App\Filament\Resources\Reviews\Tables;

use App\Models\Review;
use App\Services\Admin\ReviewAdmin;
use Filament\Actions\Action;
use Filament\Actions\BulkAction;
use Filament\Actions\BulkActionGroup;
use Filament\Notifications\Notification;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Filters\SelectFilter;
use Filament\Tables\Filters\TernaryFilter;
use Filament\Tables\Filters\TrashedFilter;
use Filament\Tables\Table;
use Illuminate\Support\Collection;

class ReviewsTable
{
    public static function configure(Table $table): Table
    {
        return $table
            ->columns([
                TextColumn::make('created_at')
                    ->label('Written')
                    ->dateTime('d M Y, H:i')
                    ->timezone(config('admin.timezone'))
                    ->sortable(),
                TextColumn::make('cafe.name')
                    ->label('Cafe')
                    ->searchable()
                    ->limit(30),
                TextColumn::make('user.username')
                    ->label('Author')
                    ->searchable(),
                TextColumn::make('rating')
                    ->formatStateUsing(fn (mixed $state): string => "{$state} / 5")
                    ->sortable(),
                TextColumn::make('comment')
                    ->searchable()
                    ->placeholder('(no text)')
                    ->limit(80)
                    ->tooltip(fn (Review $record): ?string => $record->comment)
                    ->wrap(),
                TextColumn::make('status')
                    ->state(fn (Review $record): string => match (true) {
                        $record->trashed() => 'Deleted',
                        $record->is_hidden => 'Hidden',
                        default => 'Visible',
                    })
                    ->badge()
                    ->color(fn (string $state): string => match ($state) {
                        'Deleted' => 'danger',
                        'Hidden' => 'warning',
                        default => 'success',
                    }),
            ])
            ->filters([
                SelectFilter::make('rating')
                    ->options([1 => '1', 2 => '2', 3 => '3', 4 => '4', 5 => '5']),
                TernaryFilter::make('is_hidden')
                    ->label('Hidden by admins')
                    ->trueLabel('Hidden')
                    ->falseLabel('Not hidden'),
                TrashedFilter::make()
                    ->label('Deleted'),
            ])
            ->recordActions([
                Action::make('hide')
                    ->label('Hide')
                    ->icon('heroicon-o-eye-slash')
                    ->color('warning')
                    ->iconButton()
                    ->tooltip('Hide')
                    ->requiresConfirmation()
                    ->modalHeading('Hide this review?')
                    ->modalDescription('It disappears from the app and no longer counts towards the cafe rating. You can show it again later. The author is not told.')
                    ->visible(fn (Review $record): bool => ! $record->trashed() && ! $record->is_hidden)
                    ->action(function (Review $record) {
                        app(ReviewAdmin::class)->hide($record);

                        Notification::make()->title('Review hidden')->success()->send();
                    }),
                Action::make('unhide')
                    ->label('Show again')
                    ->icon('heroicon-o-eye')
                    ->color('success')
                    ->iconButton()
                    ->tooltip('Show again')
                    ->requiresConfirmation()
                    ->modalHeading('Show this review again?')
                    ->visible(fn (Review $record): bool => ! $record->trashed() && $record->is_hidden)
                    ->action(function (Review $record) {
                        app(ReviewAdmin::class)->unhide($record);

                        Notification::make()->title('Review shown again')->success()->send();
                    }),
                Action::make('remove')
                    ->label('Delete')
                    ->icon('heroicon-o-trash')
                    ->color('danger')
                    ->iconButton()
                    ->tooltip('Delete')
                    ->requiresConfirmation()
                    ->modalHeading('Delete this review?')
                    ->modalDescription('The cafe rating is recalculated without it, and its author can write a new review for this cafe.')
                    ->visible(fn (Review $record): bool => ! $record->trashed())
                    ->action(function (Review $record) {
                        app(ReviewAdmin::class)->delete($record);

                        Notification::make()->title('Review deleted')->success()->send();
                    }),
            ])
            ->toolbarActions([
                BulkActionGroup::make([
                    BulkAction::make('hideSelected')
                        ->label('Hide selected')
                        ->icon('heroicon-o-eye-slash')
                        ->color('warning')
                        ->requiresConfirmation()
                        ->deselectRecordsAfterCompletion()
                        ->action(function (Collection $records) {
                            $records->each(fn (Review $record) => app(ReviewAdmin::class)->hide($record));

                            Notification::make()->title('Reviews hidden')->success()->send();
                        }),
                    BulkAction::make('removeSelected')
                        ->label('Delete selected')
                        ->icon('heroicon-o-trash')
                        ->color('danger')
                        ->requiresConfirmation()
                        ->deselectRecordsAfterCompletion()
                        ->action(function (Collection $records) {
                            $records->each(fn (Review $record) => app(ReviewAdmin::class)->delete($record));

                            Notification::make()->title('Reviews deleted')->success()->send();
                        }),
                ]),
            ])
            ->defaultSort('created_at', 'desc')
            ->defaultPaginationPageOption(25);
    }
}
