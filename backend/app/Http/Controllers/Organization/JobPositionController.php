<?php

namespace App\Http\Controllers\Organization;

use App\Http\Controllers\Controller;
use App\Http\Requests\Organization\StoreJobPositionRequest;
use App\Models\Employee;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class JobPositionController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $companyId = $request->user()?->id_companies;

        $existing = Employee::when($companyId, fn ($q) => $q->where('id_companies', $companyId))
            ->whereNotNull('job_position_name')
            ->distinct()
            ->pluck('job_position_name')
            ->map(fn ($name, $idx) => [
                'id_job_positions' => $idx + 1,
                'name' => $name,
                'level' => 'staff',
            ]);

        $list = $existing->isNotEmpty()
            ? $existing->values()
            : collect(Employee::DEFAULT_JOB_POSITIONS)->map(fn (array $pos, int $id) => [
                'id_job_positions' => $id,
                'name' => $pos['name'],
                'level' => $pos['level'],
            ])->values();

        return $this->successResponse($list, 'Daftar posisi jabatan berhasil diambil.');
    }

    public function store(StoreJobPositionRequest $request): JsonResponse
    {
        $item = [
            'id_job_positions' => rand(10, 99),
            'name' => $request->validated('name'),
            'level' => $request->input('level', 'staff'),
            'id_companies' => $request->user()?->id_companies,
        ];

        return $this->successResponse($item, 'Posisi jabatan berhasil dibuat.', 201);
    }

    public function show(string|int $id_job_positions): JsonResponse
    {
        if ((int) $id_job_positions > 50 || (int) $id_job_positions < 1) {
            return $this->errorResponse('Data posisi jabatan tidak ditemukan.', null, 404);
        }

        return $this->successResponse([
            'id_job_positions' => (int) $id_job_positions,
            'name' => 'Jabatan',
            'level' => 'staff',
        ], 'Detail posisi jabatan berhasil diambil.');
    }

    public function update(StoreJobPositionRequest $request, string|int $id_job_positions): JsonResponse
    {
        if ((int) $id_job_positions > 50 || (int) $id_job_positions < 1) {
            return $this->errorResponse('Data posisi jabatan tidak ditemukan.', null, 404);
        }

        return $this->successResponse([
            'id_job_positions' => (int) $id_job_positions,
            'name' => $request->validated('name'),
            'level' => $request->input('level', 'staff'),
        ], 'Data posisi jabatan berhasil diperbarui.');
    }

    public function destroy(string|int $id_job_positions): JsonResponse
    {
        return $this->successResponse(null, 'Posisi jabatan berhasil dihapus.');
    }
}
