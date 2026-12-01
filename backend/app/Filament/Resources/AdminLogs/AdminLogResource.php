<?php

namespace App\Filament\Resources\AdminLogs;

use App\Filament\Resources\AdminLogs\Pages\ListAdminLogs;
use App\Filament\Resources\AdminLogs\Tables\AdminLogsTable;
use App\Models\AdminLog;
use BackedEnum;
use Filament\Resources\Resource;
use Filament\Tables\Table;

/**
 * A read-only list of what admins did. Entries cannot be created, edited or deleted here.
 */
class AdminLogResource extends Resource
{
    protected static ?string $model = AdminLog::class;

    protected static string|BackedEnum|null $navigationIcon = 'heroicon-o-clipboard-document-list';

    protected static ?string $navigationLabel = 'Admin log';

    protected static ?string $modelLabel = 'log entry';

    protected static ?string $pluralModelLabel = 'admin log';

    protected static ?int $navigationSort = 90;

    public static function table(Table $table): Table
    {
        return AdminLogsTable::configure($table);
    }

    public static function getPages(): array
    {
        return [
            'index' => ListAdminLogs::route('/'),
        ];
    }

    public static function canCreate(): bool
    {
        return false;
    }
}
