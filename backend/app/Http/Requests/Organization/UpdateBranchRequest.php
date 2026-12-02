<?php

namespace App\Http\Requests\Organization;

class UpdateBranchRequest extends StoreBranchRequest
{
    public function rules(): array
    {
        return [
            'name' => ['sometimes', 'required', 'string', 'max:100'],
            'address' => ['sometimes', 'required', 'string'],
            'latitude' => ['sometimes', 'required', 'numeric', 'between:-90,90'],
            'longitude' => ['sometimes', 'required', 'numeric', 'between:-180,180'],
            'radius_meters' => ['sometimes', 'required', 'integer', 'min:1'],
        ];
    }

    public function messages(): array
    {
        return array_merge(parent::messages(), [
            'radius_meters.required' => 'Radius cabang wajib diisi.',
        ]);
    }
}
