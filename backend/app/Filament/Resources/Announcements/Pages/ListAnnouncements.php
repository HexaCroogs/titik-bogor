<?php

namespace App\Filament\Resources\Announcements\Pages;

use App\Filament\Resources\Announcements\AnnouncementResource;
use App\Filament\Resources\Announcements\Schemas\AnnouncementForm;
use App\Models\User;
use App\Services\Admin\AnnouncementService;
use Filament\Actions\Action;
use Filament\Notifications\Notification;
use Filament\Resources\Pages\ListRecords;

class ListAnnouncements extends ListRecords
{
    protected static string $resource = AnnouncementResource::class;

    protected function getHeaderActions(): array
    {
        return [
            Action::make('sendTest')
                ->label('Send a test to me')
                ->icon('heroicon-o-paper-airplane')
                ->color('gray')
                ->modalHeading('Send a test to yourself')
                ->modalDescription('Only your own inbox (and your phone, if push is on) gets it. Nothing is saved in the history.')
                ->modalSubmitActionLabel('Send test')
                ->schema(AnnouncementForm::components())
                ->action(function (array $data) {
                    $admin = auth('web')->user();

                    if (! $admin instanceof User) {
                        return;
                    }

                    app(AnnouncementService::class)->sendTest($admin, $data['title'], $data['body']);

                    Notification::make()->title('Test sent to your inbox')->success()->send();
                }),
            Action::make('send')
                ->label('New announcement')
                ->icon('heroicon-o-megaphone')
                ->modalHeading('Send an announcement to everyone')
                ->modalDescription(fn (): string => sprintf(
                    'It goes to the inbox of %s active accounts (and to their phones, if push is on). It cannot be taken back, so send a test to yourself first.',
                    number_format(app(AnnouncementService::class)->audience()),
                ))
                ->modalSubmitActionLabel('Send now')
                ->schema(AnnouncementForm::components())
                ->action(function (array $data) {
                    app(AnnouncementService::class)->send($data['title'], $data['body']);

                    Notification::make()
                        ->title('Announcement queued')
                        ->body('The queue worker delivers it to every inbox. The "Delivered to" number grows as it goes.')
                        ->success()
                        ->send();
                }),
        ];
    }
}
