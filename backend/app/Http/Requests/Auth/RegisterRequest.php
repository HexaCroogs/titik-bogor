<?php

namespace App\Http\Requests\Auth;

use App\Support\UsernameRules;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Support\Str;
use Illuminate\Validation\Rules\Password;

class RegisterRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    protected function prepareForValidation(): void
    {
        $username = $this->input('username');
        $email = $this->input('email');

        $this->merge([
            'username' => is_string($username) ? Str::lower(trim($username)) : $username,
            'email' => is_string($email) ? Str::lower(trim($email)) : $email,
        ]);
    }

    /**
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        // With the DNS check, an address on a domain that cannot receive mail is refused.
        $emailRule = config('verification.check_dns') ? 'email:rfc,dns' : 'email';

        return [
            'name' => ['required', 'string', 'max:100'],
            'username' => ['required', ...UsernameRules::make()],
            'email' => ['required', 'string', $emailRule, 'max:255', 'unique:users,email'],
            'password' => ['required', 'string', Password::min(8)->letters()->numbers()],
            'device_name' => ['nullable', 'string', 'max:100'],
        ];
    }
}
