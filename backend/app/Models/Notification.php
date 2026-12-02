<?php

namespace App\Models;

use App\Models\Traits\BelongsToCompany;
use Illuminate\Database\Eloquent\Model;

class Notification extends Model
{
    use BelongsToCompany;

    protected $table = 'notifications';
    protected $primaryKey = 'id_notifications';

    protected $fillable = [
        'id_companies',
        'id_users',
        'type',
        'title',
        'message',
        'data',
        'is_read',
        'read_at',
    ];

    protected function casts(): array
    {
        return [
            'data' => 'array',
            'is_read' => 'boolean',
            'read_at' => 'datetime',
        ];
    }
}
