<?php

namespace App\Filament\Resources\Badges\Tables;

use App\Filament\Resources\Badges\BadgeRules;
use App\Models\Badge;
use Filament\Actions\EditAction;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Columns\ToggleColumn;
use Filament\Tables\Filters\TernaryFilter;
use Filament\Tables\Table;

class BadgesTable
{
    public static function configure(Table $table): Table
    {
        return $table
            ->columns([
                TextColumn::make('icon')
                    ->label('')
                    ->size('lg'),
                TextColumn::make('name')
                    ->searchable()
                    ->sortable(),
                TextColumn::make('description')
                    ->label('How to earn it')
                    ->limit(40)
                    ->toggleable(),
                TextColumn::make('criteria_type')
                    ->label('Rule')
                    ->state(fn (Badge $record): string => BadgeRules::label($record->criteria_type))
                    ->badge()
                    ->color('gray'),
                TextColumn::make('criteria_value')
                    ->label('Number')
                    ->sortable(),
                TextColumn::make('category.name')
                    ->label('Category')
                    ->placeholder('-'),
                TextColumn::make('user_badges_count')
                    ->label('Earned by')
                    ->counts('userBadges')
                    ->sortable(),
                ToggleColumn::make('is_active')
                    ->label('On'),
                TextColumn::make('sort_order')
                    ->label('Position')
                    ->sortable()
                    ->toggleable(isToggledHiddenByDefault: true),
            ])
            ->filters([
                TernaryFilter::make('is_active')
                    ->label('Switched on'),
            ])
            ->recordActions([
                EditAction::make(),
            ])
            ->defaultSort('sort_order')
            ->defaultPaginationPageOption(25);
    }
}
