<?php

namespace App\Http\Requests\Attendance;

class ClockOutRequest extends ClockInRequest
{
    public function rules(): array
    {
        return array_merge(parent::rules(), [
            'photo' => ['nullable', 'image', 'max:2048'],
        ]);
    }
}
