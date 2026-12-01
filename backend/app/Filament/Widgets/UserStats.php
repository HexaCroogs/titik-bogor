<?php

namespace App\Filament\Widgets;

use App\Services\Admin\DashboardStats;
use Filament\Widgets\StatsOverviewWidget;
use Filament\Widgets\StatsOverviewWidget\Stat;

class UserStats extends StatsOverviewWidget
{
    protected static ?bool $isLazyLoaded = false;

    protected static ?int $sort = 1;

    protected ?string $pollingInterval = '30s';

    protected function getStats(): array
    {
        $users = app(DashboardStats::class)->users();
        $minutes = (int) config('admin.online_minutes');

        return [
            Stat::make('Users', number_format($users['total']))
                ->description(number_format($users['joined_week']).' joined in the last 7 days')
                ->descriptionIcon('heroicon-m-user-plus')
                ->color('primary'),
            Stat::make('Online now', number_format($users['online']))
                ->description("Used the app in the last {$minutes} minutes")
                ->descriptionIcon('heroicon-m-bolt')
                ->color('success'),
            Stat::make('Active today', number_format($users['today']))
                ->description('Since midnight, Jakarta time'),
            Stat::make('Active this week', number_format($users['week']))
                ->description('In the last 7 days'),
        ];
    }
}
