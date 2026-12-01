<?php

namespace App\Filament\Widgets;

use App\Services\Admin\DashboardStats;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Table;
use Filament\Widgets\TableWidget;

class TopCafes extends TableWidget
{
    protected static ?bool $isLazyLoaded = false;

    protected static ?int $sort = 4;

    protected int|string|array $columnSpan = 1;

    public function table(Table $table): Table
    {
        return $table
            ->heading('Most visited cafes')
            ->description('Check-ins in the last 30 days')
            ->query(app(DashboardStats::class)->topCafes())
            ->columns([
                TextColumn::make('name'),
                TextColumn::make('visits')
                    ->label('Check-ins')
                    ->numeric(),
                TextColumn::make('rating_avg')
                    ->label('Rating')
                    ->numeric(decimalPlaces: 1),
            ])
            ->paginated(false)
            ->emptyStateHeading('No check-ins yet');
    }
}
