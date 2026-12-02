<?php

namespace App\Filament\Resources\Badges\Schemas;

use App\Enums\BadgeCriteria;
use App\Filament\Resources\Badges\BadgeRules;
use App\Models\Badge;
use App\Models\Category;
use Filament\Forms\Components\Select;
use Filament\Forms\Components\TextInput;
use Filament\Forms\Components\Toggle;
use Filament\Schemas\Components\Section;
use Filament\Schemas\Components\Utilities\Get;
use Filament\Schemas\Schema;

class BadgeForm
{
    public static function configure(Schema $schema): Schema
    {
        return $schema->components([
            Section::make('Badge')
                ->description('What players see on their badge screen. Write it in Indonesian, like the rest of the app.')
                ->schema([
                    TextInput::make('name')
                        ->required()
                        ->maxLength(60)
                        ->unique(ignoreRecord: true),
                    TextInput::make('icon')
                        ->label('Emoji')
                        ->required()
                        ->maxLength(16)
                        ->helperText('One emoji, for example ☕ or 🏆.'),
                    TextInput::make('description')
                        ->label('How to earn it')
                        ->required()
                        ->maxLength(160)
                        ->helperText('Short, for example "10 check-in". It is shown under the badge.')
                        ->columnSpanFull(),
                ])
                ->columns(2),

            Section::make('Rule')
                ->description('When a player gets the badge. It is checked after every check-in and every review, so a new badge reaches players who already qualify at their next one.')
                ->schema([
                    Select::make('criteria_type')
                        ->label('What counts')
                        ->options(BadgeRules::options())
                        ->required()
                        ->live()
                        ->helperText('Changing the rule of an existing badge never takes it back from players who already have it.'),
                    TextInput::make('criteria_value')
                        ->label('Number')
                        ->required()
                        ->numeric()
                        ->integer()
                        ->minValue(1)
                        ->maxValue(100000)
                        ->helperText(fn (Get $get): string => ($rule = BadgeCriteria::tryFrom((string) $get('criteria_type')))
                            ? BadgeRules::numberHelp($rule)
                            : 'How many it takes to earn the badge.'),
                    Select::make('category_id')
                        ->label('Category')
                        ->options(fn (): array => Category::query()->orderBy('name')->pluck('name', 'id')->all())
                        ->visible(fn (Get $get): bool => $get('criteria_type') === BadgeCriteria::CategoryCheckins->value)
                        ->required(fn (Get $get): bool => $get('criteria_type') === BadgeCriteria::CategoryCheckins->value)
                        ->helperText('Only check-ins at places of this category count.'),
                ])
                ->columns(2),

            Section::make('Show and order')
                ->schema([
                    Toggle::make('is_active')
                        ->label('Switched on')
                        ->default(true)
                        ->helperText('Off means hidden in the app and not given out. Players who already earned it keep it in their profile.'),
                    TextInput::make('sort_order')
                        ->label('Position')
                        ->required()
                        ->numeric()
                        ->integer()
                        ->minValue(0)
                        ->maxValue(65535)
                        ->default(fn (): int => (int) Badge::query()->max('sort_order') + 1)
                        ->helperText('Smaller numbers come first on the badge screen.'),
                    TextInput::make('code')
                        ->label('Code')
                        ->disabled()
                        ->dehydrated(false)
                        ->visibleOn('edit')
                        ->helperText('Made from the name when the badge was created, and never changes.'),
                ])
                ->columns(2),
        ]);
    }

    /**
     * Tidies what the form sends before it is saved: only a category badge keeps a category.
     *
     * @param  array<string, mixed>  $data
     * @return array<string, mixed>
     */
    public static function normalize(array $data): array
    {
        $isCategory = ($data['criteria_type'] ?? null) === BadgeCriteria::CategoryCheckins->value;

        $data['category_id'] = $isCategory ? ($data['category_id'] ?? null) : null;

        return $data;
    }
}
