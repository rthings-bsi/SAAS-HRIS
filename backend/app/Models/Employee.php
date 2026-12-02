<?php

namespace App\Models;

use App\Models\Traits\BelongsToCompany;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Employee extends Model
{
    use BelongsToCompany;

    public const DEFAULT_DEPARTMENTS = [
        1 => ['name' => 'Teknologi Informasi', 'description' => 'Departemen IT & Software Engineering'],
        2 => ['name' => 'Sumber Daya Manusia', 'description' => 'Human Resources & Talent Management'],
        3 => ['name' => 'Operasional & Produksi', 'description' => 'Operasional Pabrik & Logistik'],
        4 => ['name' => 'Keuangan & Akuntansi', 'description' => 'Finance & Accounting'],
        5 => ['name' => 'Pemasaran & Penjualan', 'description' => 'Marketing & Sales'],
    ];

    public const DEFAULT_JOB_POSITIONS = [
        1 => ['name' => 'Direktur Utama', 'level' => 'director'],
        2 => ['name' => 'Manajer HRD', 'level' => 'manager'],
        3 => ['name' => 'Software Engineer', 'level' => 'staff'],
        4 => ['name' => 'Staff Administrasi', 'level' => 'staff'],
        5 => ['name' => 'Operator Mesin', 'level' => 'staff'],
    ];

    protected $table = 'employees';
    protected $primaryKey = 'id_employees';

    protected $fillable = [
        'id_companies',
        'id_users',
        'department_name',
        'job_position_name',
        'id_shifts',
        'annual_leave_quota',
        'nik',
        'phone',
        'gender',
        'birth_date',
        'hire_date',
        'employment_status',
        'basic_salary',
        'allowance_fixed',
        'bank_name',
        'bank_account_number',
        'bank_account_holder',
    ];

    protected $appends = [
        'branch',
        'department',
        'job_position',
        'id_branches',
        'id_departments',
        'id_job_positions',
    ];

    protected function casts(): array
    {
        return [
            'birth_date' => 'date',
            'hire_date' => 'date',
            'basic_salary' => 'decimal:2',
            'allowance_fixed' => 'decimal:2',
            'annual_leave_quota' => 'integer',
        ];
    }

    public static function resolveDepartmentName(int|string $id): string
    {
        return self::DEFAULT_DEPARTMENTS[(int) $id]['name'] ?? ('Departemen ' . $id);
    }

    public static function resolveJobPositionName(int|string $id): string
    {
        return self::DEFAULT_JOB_POSITIONS[(int) $id]['name'] ?? ('Jabatan ' . $id);
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class, 'id_users', 'id_users');
    }

    public function shift(): BelongsTo
    {
        return $this->belongsTo(Shift::class, 'id_shifts', 'id_shifts');
    }

    public function getBranchAttribute(): ?object
    {
        $company = $this->company;
        if (! $company || $company->latitude === null || $company->longitude === null) {
            return null;
        }

        return (object) [
            'id_branches' => 1,
            'name' => $company->name,
            'address' => $company->address,
            'latitude' => (float) $company->latitude,
            'longitude' => (float) $company->longitude,
            'radius_meters' => (int) ($company->radius_meters ?: 100),
        ];
    }

    public function getDepartmentAttribute(): ?object
    {
        return $this->department_name ? (object) ['id_departments' => $this->id_departments ?? 1, 'name' => $this->department_name] : null;
    }

    public function getJobPositionAttribute(): ?object
    {
        return $this->job_position_name ? (object) ['id_job_positions' => $this->id_job_positions ?? 1, 'name' => $this->job_position_name] : null;
    }

    public function getIdBranchesAttribute(): int
    {
        return 1;
    }

    public function getIdDepartmentsAttribute(): ?int
    {
        if (! $this->department_name) {
            return null;
        }

        $names = array_map(fn (array $dept): string => $dept['name'], self::DEFAULT_DEPARTMENTS);

        return array_search($this->department_name, $names, true) ?: 1;
    }

    public function getIdJobPositionsAttribute(): ?int
    {
        if (! $this->job_position_name) {
            return null;
        }

        $names = array_map(fn (array $pos): string => $pos['name'], self::DEFAULT_JOB_POSITIONS);

        return array_search($this->job_position_name, $names, true) ?: 3;
    }
}
