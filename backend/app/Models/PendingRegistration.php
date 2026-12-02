<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

/** A sign-up that is waiting for its emailed code. It becomes a `User` when the code is right. */
class PendingRegistration extends Model
{
    protected $fillable = ['email', 'name', 'username', 'password', 'device_name'];

    protected $hidden = ['password'];

    protected function casts(): array
    {
        return [
            // Hashed as soon as it is set, so the plain password is never written to the database.
            'password' => 'hashed',
        ];
    }
}
