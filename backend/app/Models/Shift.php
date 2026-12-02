<?php

namespace App\Models;

use App\Models\Traits\BelongsToCompany;
use Illuminate\Database\Eloquent\Model;

class Shift extends Model
{
    use BelongsToCompany;

    protected $table = 'shifts';
    protected $primaryKey = 'id_shifts';

    protected $fillable = [
        'id_companies',
        'name',
        'start_time',
        'end_time',
        'late_tolerance_minutes',
    ];

    protected function casts(): array
    {
        return [
            'late_tolerance_minutes' => 'integer',
        ];
    }
}
