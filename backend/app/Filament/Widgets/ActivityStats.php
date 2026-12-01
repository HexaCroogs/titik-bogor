<?php

namespace App\Filament\Widgets;

use App\Services\Admin\DashboardStats;
use Filament\Widgets\StatsOverviewWidget;
use Filament\Widgets\StatsOverviewWidget\Stat;

class ActivityStats extends StatsOverviewWidget
{
    protected static ?bool $isLazyLoaded = false;

    protected static ?int $sort = 2;

    protected ?string $pollingInterval = '60s';

    protected function getStats(): array
    {
        $stats = app(DashboardStats::class);
        $cafes = $stats->cafes();
        $checkIns = $stats->checkIns();
        $reviews = $stats->reviews();

        return [
            Stat::make('Cafes', number_format($cafes['visible']))
                ->description(number_format($cafes['hidden']).' hidden from the app')
                ->descriptionIcon('heroicon-m-map-pin'),
            Stat::make('Check-ins today', number_format($checkIns['today']))
                ->description(number_format($checkIns['week']).' in the last 7 days')
                ->chart(array_values($stats->checkInsPerDay(7)))
                ->color('warning'),
            Stat::make('Reviews', number_format($reviews['visible']))
                ->description(number_format($reviews['hidden']).' hidden by admins')
                ->descriptionIcon('heroicon-m-chat-bubble-left-ellipsis'),
            Stat::make('Average rating', $reviews['average'] === null ? '-' : number_format($reviews['average'], 1))
                ->description($reviews['average'] === null ? 'No reviews yet' : 'From '.number_format($reviews['visible']).' reviews')
                ->descriptionIcon('heroicon-m-star'),
        ];
    }
}
