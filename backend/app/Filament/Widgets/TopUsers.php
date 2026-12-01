<?php

namespace App\Filament\Widgets;

use App\Services\Admin\DashboardStats;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Table;
use Filament\Widgets\TableWidget;

class TopUsers extends TableWidget
{
    protected static ?bool $isLazyLoaded = false;

    protected static ?int $sort = 5;

    protected int|string|array $columnSpan = 1;

    public function table(Table $table): Table
    {
        return $table
            ->heading('Top users')
            ->description('Most points, the same order as the leaderboard')
            ->query(app(DashboardStats::class)->topUsers())
            ->columns([
                TextColumn::make('username'),
                TextColumn::make('total_points')
                    ->label('Points')
                    ->numeric(),
                TextColumn::make('total_checkins')
                    ->label('Check-ins')
                    ->numeric(),
            ])
            ->paginated(false)
            ->emptyStateHeading('Nobody has points yet');
    }
}
