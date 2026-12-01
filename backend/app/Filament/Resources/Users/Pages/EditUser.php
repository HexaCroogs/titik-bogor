<?php

namespace App\Filament\Resources\Users\Pages;

use App\Filament\Resources\Users\Actions\UserActions;
use App\Filament\Resources\Users\UserResource;
use App\Services\Admin\UserAdmin;
use Filament\Resources\Pages\EditRecord;
use Illuminate\Database\Eloquent\Model;

class EditUser extends EditRecord
{
    protected static string $resource = UserResource::class;

    protected function getHeaderActions(): array
    {
        return [
            UserActions::block(),
            UserActions::unblock(),
            UserActions::delete(redirectToList: true),
        ];
    }

    /** Saving goes through the user service, so only the allowed fields change and the change is logged. */
    protected function handleRecordUpdate(Model $record, array $data): Model
    {
        return app(UserAdmin::class)->update($record, $data);
    }
}
