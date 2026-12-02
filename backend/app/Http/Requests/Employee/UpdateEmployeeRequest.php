<?php

namespace App\Http\Requests\Employee;

use App\Models\Employee;
use Illuminate\Validation\Rule;

class UpdateEmployeeRequest extends StoreEmployeeRequest
{
    public function rules(): array
    {
        $userId = Employee::withoutGlobalScopes()->find($this->route('id_employees'))?->id_users;

        return array_merge(parent::rules(), [
            'name' => ['sometimes', 'required', 'string', 'max:150'],
            'email' => [
                'sometimes',
                'required',
                'string',
                'email',
                'max:150',
                Rule::unique('users', 'email')->ignore($userId, 'id_users'),
            ],
            'password' => ['nullable', 'string', 'min:8'],
            'role' => ['sometimes', 'nullable', 'string', Rule::in(['owner', 'hr', 'manager', 'employee'])],
            'id_branches' => ['sometimes', 'nullable'],
            'nik' => ['sometimes', 'required', 'string', 'max:50'],
            'gender' => ['sometimes', 'required', 'in:male,female'],
            'hire_date' => ['sometimes', 'required', 'date_format:Y-m-d'],
            'employment_status' => ['sometimes', 'nullable', 'in:permanent,contract,probation,intern'],
        ]);
    }
}
