<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

/** A live 6-digit code for one email address. Written by `EmailCodes` only. */
class EmailCode extends Model
{
    public $timestamps = false;

    protected $guarded = ['*'];

    protected function casts(): array
    {
        return [
            'attempts' => 'integer',
            'expires_at' => 'datetime',
            'created_at' => 'datetime',
        ];
    }
}
