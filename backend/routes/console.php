<?php

use Illuminate\Foundation\Inspiring;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\Schedule;

Artisan::command('inspire', function () {
    $this->comment(Inspiring::quote());
})->purpose('Display an inspiring quote');

Schedule::command('data:prune')->dailyAt('03:00')->timezone('Asia/Jakarta')->withoutOverlapping();
Schedule::command('points:check')->dailyAt('03:30')->timezone('Asia/Jakarta')->withoutOverlapping();
Schedule::command('routing:check --probe')->everyThreeHours()->withoutOverlapping();

Schedule::command('accounts:prune-unverified')->dailyAt('04:00')->timezone('Asia/Jakarta')->withoutOverlapping();
