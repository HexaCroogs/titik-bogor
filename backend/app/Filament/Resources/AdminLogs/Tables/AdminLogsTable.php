<?php

namespace App\Filament\Resources\AdminLogs\Tables;

use App\Models\AdminLog;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Filters\SelectFilter;
use Filament\Tables\Table;

class AdminLogsTable
{
    public static function configure(Table $table): Table
    {
        return $table
            ->columns([
                TextColumn::make('created_at')
                    ->label('When')
                    ->dateTime('d M Y, H:i')
                    ->timezone(config('admin.timezone'))
                    ->sortable(),
                TextColumn::make('admin_name')
                    ->label('Admin')
                    ->searchable(),
                TextColumn::make('action')
                    ->badge()
                    ->color(fn (string $state): string => match (true) {
                        str_ends_with($state, '.deleted'), str_ends_with($state, '.purged') => 'danger',
                        str_ends_with($state, '.created') => 'success',
                        default => 'gray',
                    })
                    ->searchable(),
                TextColumn::make('subject_label')
                    ->label('Item')
                    ->limit(40)
                    ->searchable(),
                TextColumn::make('summary')
                    ->label('Details')
                    ->state(fn (AdminLog $record): string => $record->summary())
                    ->wrap(),
                TextColumn::make('ip_address')
                    ->label('IP')
                    ->toggleable(isToggledHiddenByDefault: true),
            ])
            ->filters([
                SelectFilter::make('action')
                    ->options(fn (): array => AdminLog::query()
                        ->distinct()
                        ->orderBy('action')
                        ->pluck('action', 'action')
                        ->all()),
                SelectFilter::make('admin_id')
                    ->label('Admin')
                    ->relationship('admin', 'username'),
            ])
            ->defaultSort('created_at', 'desc')
            ->defaultPaginationPageOption(25);
    }
}
