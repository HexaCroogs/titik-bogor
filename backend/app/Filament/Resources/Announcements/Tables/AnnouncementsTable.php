<?php

namespace App\Filament\Resources\Announcements\Tables;

use App\Models\Announcement;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Table;

class AnnouncementsTable
{
    public static function configure(Table $table): Table
    {
        return $table
            ->columns([
                TextColumn::make('sent_at')
                    ->label('Sent')
                    ->dateTime('d M Y, H:i')
                    ->timezone(config('admin.timezone'))
                    ->sortable(),
                TextColumn::make('title')
                    ->label('Headline')
                    ->searchable()
                    ->limit(40),
                TextColumn::make('body')
                    ->label('Message')
                    ->limit(80)
                    ->tooltip(fn (Announcement $record): string => $record->body)
                    ->wrap(),
                TextColumn::make('admin.username')
                    ->label('Sent by')
                    ->placeholder('(deleted admin)'),
                TextColumn::make('recipient_count')
                    ->label('Delivered to')
                    ->numeric()
                    ->sortable(),
            ])
            ->defaultSort('sent_at', 'desc')
            ->defaultPaginationPageOption(25);
    }
}
