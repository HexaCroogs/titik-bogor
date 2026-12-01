<?php

namespace App\Filament\Resources\Users\Schemas;

use Filament\Forms\Components\TextInput;
use Filament\Schemas\Components\Section;
use Filament\Schemas\Schema;
use Illuminate\Support\Carbon;

class UserForm
{
    public static function configure(Schema $schema): Schema
    {
        $when = fn (mixed $state, string $empty): string => $state
            ? Carbon::parse($state)->timezone(config('admin.timezone'))->format('d M Y, H:i')
            : $empty;

        return $schema->components([
            Section::make('Account')
                ->description('What the user entered when they signed up. Passwords and roles cannot be changed here.')
                ->schema([
                    TextInput::make('name')
                        ->required()
                        ->maxLength(255),
                    TextInput::make('username')
                        ->required()
                        ->minLength(3)
                        ->maxLength(20)
                        ->regex('/^[a-z0-9_]+$/')
                        ->unique(ignoreRecord: true)
                        ->helperText('Lowercase letters, numbers and underscores.'),
                    TextInput::make('email')
                        ->email()
                        ->required()
                        ->maxLength(255)
                        ->unique(ignoreRecord: true),
                ])
                ->columns(3),

            Section::make('Activity')
                ->description('Read-only. Points and check-ins change only when you remove a check-in, in the table below.')
                ->schema([
                    TextInput::make('is_active')
                        ->label('Status')
                        ->formatStateUsing(fn (mixed $state): string => $state ? 'Active' : 'Blocked')
                        ->disabled()
                        ->dehydrated(false),
                    TextInput::make('role')
                        ->formatStateUsing(fn (mixed $state): string => $state === 'admin' ? 'Admin' : 'Player')
                        ->disabled()
                        ->dehydrated(false),
                    TextInput::make('total_points')
                        ->label('Points')
                        ->formatStateUsing(fn (mixed $state): string => number_format((int) $state))
                        ->disabled()
                        ->dehydrated(false),
                    TextInput::make('total_checkins')
                        ->label('Check-ins')
                        ->formatStateUsing(fn (mixed $state): string => number_format((int) $state))
                        ->disabled()
                        ->dehydrated(false),
                    TextInput::make('last_seen_at')
                        ->label('Last seen')
                        ->formatStateUsing(fn (mixed $state): string => $when($state, 'Never'))
                        ->disabled()
                        ->dehydrated(false),
                    TextInput::make('created_at')
                        ->label('Joined')
                        ->formatStateUsing(fn (mixed $state): string => $when($state, '-'))
                        ->disabled()
                        ->dehydrated(false),
                ])
                ->columns(3),
        ]);
    }
}
