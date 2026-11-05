<?php

namespace App\Filament\Resources\Cafes\Schemas;

use App\Services\CafeImporter;
use Filament\Forms\Components\Select;
use Filament\Forms\Components\Textarea;
use Filament\Forms\Components\TextInput;
use Filament\Forms\Components\Toggle;
use Filament\Schemas\Components\Section;
use Filament\Schemas\Schema;

class CafeForm
{
    public static function configure(Schema $schema): Schema
    {
        [$minLat, $maxLat] = CafeImporter::LATITUDE_RANGE;
        [$minLng, $maxLng] = CafeImporter::LONGITUDE_RANGE;

        return $schema->components([
            Section::make('Place')
                ->schema([
                    TextInput::make('name')
                        ->required()
                        ->maxLength(150),
                    Select::make('category_id')
                        ->label('Category')
                        ->relationship('category', 'name')
                        ->required()
                        ->preload(),
                    Toggle::make('is_active')
                        ->label('Visible in the app')
                        ->default(true),
                    Textarea::make('description')
                        ->rows(3)
                        ->columnSpanFull(),
                ])
                ->columns(2),

            Section::make('Location')
                ->description('Decimal degrees. The map point is calculated from these two numbers.')
                ->schema([
                    TextInput::make('latitude')
                        ->required()
                        ->numeric()
                        ->step('any')
                        ->minValue($minLat)
                        ->maxValue($maxLat)
                        ->helperText('For example -6.5950 (south is negative).'),
                    TextInput::make('longitude')
                        ->required()
                        ->numeric()
                        ->step('any')
                        ->minValue($minLng)
                        ->maxValue($maxLng)
                        ->helperText('For example 106.7942.'),
                    Textarea::make('address')
                        ->rows(2)
                        ->columnSpanFull(),
                ])
                ->columns(2),

            Section::make('Contact and opening hours')
                ->schema([
                    TextInput::make('phone')
                        ->tel()
                        ->maxLength(50),
                    TextInput::make('website')
                        ->url()
                        ->maxLength(500),
                    Textarea::make('opening_hours')
                        ->rows(2)
                        ->helperText('For example: Mo-Su 08:00-22:00')
                        ->columnSpanFull(),
                ])
                ->columns(2),
        ]);
    }
}
