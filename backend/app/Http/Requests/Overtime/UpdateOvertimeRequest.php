<?php

namespace App\Http\Requests\Overtime;

class UpdateOvertimeRequest extends ApplyOvertimeRequest
{
    protected function prepareForValidation(): void
    {
        if ($this->has('remove_attachment') && is_string($this->input('remove_attachment'))) {
            $parsed = filter_var(
                $this->input('remove_attachment'),
                FILTER_VALIDATE_BOOLEAN,
                FILTER_NULL_ON_FAILURE
            );
            if ($parsed !== null) {
                $this->merge(['remove_attachment' => $parsed]);
            }
        }

        parent::prepareForValidation();
    }

    public function rules(): array
    {
        $commonRules = [
            'overtime_type' => ['sometimes', 'nullable', 'string', 'max:60'],
            'reason_category' => ['sometimes', 'nullable', 'string', 'max:80'],
            'reason' => ['sometimes', 'required', 'string', 'max:1000'],
            'attachment' => ['sometimes', 'nullable', 'file', 'max:5120', 'mimes:txt,doc,docx,jpg,png,gif,xls,xlsx,pdf,jpeg'],
            'remove_attachment' => ['sometimes', 'boolean'],
        ];

        if ($this->has('entries')) {
            return array_merge($commonRules, [
                'entries' => ['required', 'array', 'min:1', 'max:62'],
                'entries.*.date' => ['required', 'date_format:Y-m-d'],
                'entries.*.end_date' => ['nullable', 'date_format:Y-m-d'],
                'entries.*.start_time' => ['required', 'date_format:H:i'],
                'entries.*.end_time' => ['required', 'date_format:H:i'],
            ]);
        }

        return array_merge($commonRules, [
            'date' => ['sometimes', 'required', 'date_format:Y-m-d'],
            'end_date' => ['sometimes', 'nullable', 'date_format:Y-m-d'],
            'start_time' => ['sometimes', 'required', 'date_format:H:i'],
            'end_time' => ['sometimes', 'required', 'date_format:H:i'],
        ]);
    }

    public function withValidator($validator): void
    {
        $validator->after(function ($validator) {
            if ($this->has('entries')) {
                $this->validateEntries($validator);
            }
        });
    }

    public function messages(): array
    {
        return array_merge(parent::messages(), [
            'remove_attachment.boolean' => 'Penanda hapus lampiran harus berupa nilai boolean.',
        ]);
    }
}
