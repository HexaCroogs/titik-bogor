<?php

namespace App\Console\Commands;

use App\Enums\Role;
use App\Models\User;
use App\Support\UsernameRules;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\Validator;
use Illuminate\Support\Str;
use Illuminate\Validation\Rules\Password;

class CreateAdminUser extends Command
{
    protected $signature = 'app:create-admin
        {--name= : Full name}
        {--username= : Lowercase username}
        {--email= : Email address}';

    protected $description = 'Create an admin account (the password is asked interactively)';

    public function handle(): int
    {
        $data = [
            'name' => $this->option('name') ?: $this->ask('Name'),
            'username' => Str::lower(trim((string) ($this->option('username') ?: $this->ask('Username')))),
            'email' => Str::lower(trim((string) ($this->option('email') ?: $this->ask('Email')))),
            'password' => $this->secret('Password'),
        ];

        $validator = Validator::make($data, [
            'name' => ['required', 'string', 'max:100'],
            'username' => ['required', ...UsernameRules::make()],
            'email' => ['required', 'email', 'max:255', 'unique:users,email'],
            'password' => ['required', Password::min(8)->letters()->numbers()],
        ]);

        if ($validator->fails()) {
            foreach ($validator->errors()->all() as $message) {
                $this->error($message);
            }

            return self::FAILURE;
        }

        $user = User::create($data);

        // The role is not mass-assignable on purpose, so set it explicitly here.
        $user->forceFill(['role' => Role::Admin])->save();

        $this->info("Admin {$user->username} created.");

        return self::SUCCESS;
    }
}
