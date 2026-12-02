<?php

namespace App\Filament\Resources\Badges\Pages;

use App\Filament\Resources\Badges\BadgeResource;
use App\Filament\Resources\Badges\Schemas\BadgeForm;
use App\Services\Admin\BadgeCode;
use Filament\Resources\Pages\CreateRecord;

class CreateBadge extends CreateRecord
{
    protected static string $resource = BadgeResource::class;

    protected function mutateFormDataBeforeCreate(array $data): array
    {
        $data = BadgeForm::normalize($data);
        $data['code'] = BadgeCode::forName($data['name']);

        return $data;
    }
}
