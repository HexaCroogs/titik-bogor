<?php

namespace App\Filament\Resources\Users\Tables;

use App\Filament\Resources\Users\Actions\UserActions;
use App\Models\User;
use Filament\Actions\EditAction;
use Filament\Tables\Columns\IconColumn;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Filters\Filter;
use Filament\Tables\Filters\SelectFilter;
use Filament\Tables\Filters\TernaryFilter;
use Filament\Tables\Table;
use Illuminate\Database\Eloquent\Builder;

class UsersTable
{
    public static function configure(Table $table): Table
    {
        return $table
            ->columns([
                TextColumn::make('username')
                    ->searchable()
                    ->sortable(),
                TextColumn::make('name')
                    ->searchable()
                    ->toggleable(),
                TextColumn::make('email')
                    ->searchable()
                    ->toggleable(),
                TextColumn::make('role')
                    ->state(fn (User $record): string => $record->isAdmin() ? 'Admin' : 'Player')
                    ->badge()
                    ->color(fn (string $state): string => $state === 'Admin' ? 'warning' : 'gray')
                    ->sortable(),
                TextColumn::make('total_points')
                    ->label('Points')
                    ->numeric()
                    ->sortable(),
                TextColumn::make('total_checkins')
                    ->label('Check-ins')
                    ->numeric()
                    ->sortable(),
                IconColumn::make('is_active')
                    ->label('Active')
                    ->boolean()
                    ->sortable(),
                TextColumn::make('last_seen_at')
                    ->label('Last seen')
                    ->since()
                    ->placeholder('Never')
                    ->sortable(),
                TextColumn::make('created_at')
                    ->label('Joined')
                    ->dateTime('d M Y')
                    ->timezone(config('admin.timezone'))
                    ->sortable()
                    ->toggleable(isToggledHiddenByDefault: true),
            ])
            ->filters([
                Filter::make('online')
                    ->label('Online now')
                    ->toggle()
                    ->query(fn (Builder $query): Builder => $query->where(
                        'last_seen_at',
                        '>=',
                        now()->subMinutes((int) config('admin.online_minutes')),
                    )),
                SelectFilter::make('role')
                    ->options(['user' => 'Player', 'admin' => 'Admin']),
                TernaryFilter::make('is_active')
                    ->label('Account status')
                    ->trueLabel('Active')
                    ->falseLabel('Blocked'),
            ])
            ->recordActions([
                EditAction::make()->label('Manage'),
                UserActions::block()->iconButton()->tooltip('Block'),
                UserActions::unblock()->iconButton()->tooltip('Unblock'),
                UserActions::delete()->iconButton()->tooltip('Delete account'),
            ])
            ->defaultSort('created_at', 'desc')
            ->defaultPaginationPageOption(25);
    }
}
