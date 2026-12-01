<?php

namespace App\Filament\Widgets;

use App\Services\Admin\DashboardStats;
use Carbon\CarbonImmutable;
use Filament\Widgets\ChartWidget;

class CheckInsChart extends ChartWidget
{
    protected static ?bool $isLazyLoaded = false;

    protected static ?int $sort = 3;

    protected ?string $heading = 'Check-ins per day';

    protected ?string $description = 'The last 14 days, Jakarta time.';

    protected ?string $maxHeight = '260px';

    protected string $color = 'warning';

    protected int|string|array $columnSpan = 'full';

    protected function getData(): array
    {
        $perDay = app(DashboardStats::class)->checkInsPerDay(14);

        return [
            'datasets' => [
                [
                    'label' => 'Check-ins',
                    'data' => array_values($perDay),
                ],
            ],
            'labels' => array_map(
                fn (string $day): string => CarbonImmutable::parse($day)->format('d M'),
                array_keys($perDay),
            ),
        ];
    }

    protected function getType(): string
    {
        return 'line';
    }
}
