<?php

namespace App\Filament\Resources\Badges\Pages;

use App\Filament\Resources\Badges\BadgeResource;
use App\Filament\Resources\Badges\Schemas\BadgeForm;
use Filament\Resources\Pages\EditRecord;

class EditBadge extends EditRecord
{
    protected static string $resource = BadgeResource::class;

    protected function mutateFormDataBeforeSave(array $data): array
    {
        return BadgeForm::normalize($data);
    }
}
