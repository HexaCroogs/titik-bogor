<?php

namespace App\Filament\Resources\Announcements\Schemas;

use Filament\Forms\Components\Textarea;
use Filament\Forms\Components\TextInput;

class AnnouncementForm
{
    /**
     * The two fields of an announcement, for the "new announcement" and "test" buttons.
     *
     * @return list<TextInput|Textarea>
     */
    public static function components(): array
    {
        return [
            TextInput::make('title')
                ->label('Headline')
                ->required()
                ->maxLength((int) config('announcements.title_max'))
                ->helperText('Shown in bold in the inbox and on the lock screen. Write it in Indonesian, like the rest of the app.'),
            Textarea::make('body')
                ->label('Message')
                ->required()
                ->rows(3)
                ->maxLength((int) config('announcements.body_max')),
        ];
    }
}
