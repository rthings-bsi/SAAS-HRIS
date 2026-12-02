<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Leave\ApprovalActionRequest;
use App\Http\Requests\Overtime\ApplyOvertimeRequest;
use App\Http\Requests\Overtime\UpdateOvertimeRequest;
use App\Models\Attendance;
use App\Models\OvertimeRequest;
use App\Services\Overtime\OvertimeService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\ValidationException;

class OvertimeController extends Controller
{
    public function __construct(
        protected OvertimeService $overtimeService
    ) {}

    /**
     * Melampirkan jam masuk/keluar aktual pada tanggal lembur secara batch (tanpa N+1).
     */
    private function attachActualAttendance(iterable $items, int $companyId): void
    {
        $rows = collect($items);
        if ($rows->isEmpty()) {
            return;
        }

        $employeeIds = $rows->pluck('id_employees')->filter()->unique()->values();
        $dates = collect();

        foreach ($rows as $row) {
            $dates->push(OvertimeService::resolveDateString($row->date));
            if ($row->relationLoaded('items') && $row->items->isNotEmpty()) {
                foreach ($row->items as $child) {
                    $dates->push(OvertimeService::resolveDateString($child->date));
                }
            }
        }

        $dates = $dates->filter()->unique()->values();

        if ($employeeIds->isEmpty() || $dates->isEmpty()) {
            return;
        }

        $attendances = Attendance::where('id_companies', $companyId)
            ->whereIn('id_employees', $employeeIds)
            ->whereIn('date', $dates)
            ->get()
            ->keyBy(fn ($att) => $att->id_employees . '|' . OvertimeService::resolveDateString($att->date));

        foreach ($rows as $row) {
            $att = $attendances->get($row->id_employees . '|' . OvertimeService::resolveDateString($row->date));
            $row->setAttribute('actual_clock_in', $att?->clock_in_time);
            $row->setAttribute('actual_clock_out', $att?->clock_out_time);

            if ($row->relationLoaded('items') && $row->items->isNotEmpty()) {
                foreach ($row->items as $child) {
                    $childAtt = $attendances->get($row->id_employees . '|' . OvertimeService::resolveDateString($child->date));
                    $child->setAttribute('actual_clock_in', $childAtt?->clock_in_time);
                    $child->setAttribute('actual_clock_out', $childAtt?->clock_out_time);
                }
            }
        }
    }

    public function myRequests(Request $request): JsonResponse
    {
        $employee = $this->requireEmployee(404, $request);
        if ($employee instanceof JsonResponse) {
            return $employee;
        }

        $query = OvertimeRequest::where('id_employees', $employee->id_employees)
            ->with(['items', 'employee.user', 'employee.shift', 'approver']);

        if ($request->filled('status')) {
            $query->where('status', $request->input('status'));
        }

        if ($request->filled('month')) {
            $monthPrefix = $request->input('month') . '%';
            $query->where(function ($q) use ($monthPrefix) {
                $q->where('date', 'like', $monthPrefix)
                    ->orWhereHas('items', function ($iq) use ($monthPrefix) {
                        $iq->where('date', 'like', $monthPrefix);
                    });
            });
        }

        $perPage = (int) $request->input('per_page', 15);
        $requests = $query->orderByDesc('date')->orderByDesc('id_overtime_requests')->paginate($perPage);
        $this->attachActualAttendance($requests->getCollection(), (int) $employee->id_companies);

        return $this->successResponse($requests, 'Riwayat pengajuan lembur berhasil diambil.');
    }

    public function applyOvertime(ApplyOvertimeRequest $request): JsonResponse
    {
        $employee = $this->requireEmployee(404, $request);
        if ($employee instanceof JsonResponse) {
            return $employee;
        }

        try {
            $validated = $request->validated();
            $attachment = $request->file('attachment');

            if (isset($validated['entries'])) {
                $overtime = $this->overtimeService->applyOvertimeBatch(
                    $employee,
                    $validated['entries'],
                    $validated['reason'],
                    $validated['overtime_type'] ?? null,
                    $validated['reason_category'] ?? null,
                    $attachment
                );
                $itemCount = $overtime->items->count();
                $message = $itemCount > 1
                    ? "Pengajuan lembur ({$itemCount} sesi) berhasil dikirim."
                    : 'Pengajuan lembur berhasil dikirim.';
            } else {
                $overtime = $this->overtimeService->applyOvertime($employee, $validated, $attachment);
                $message = 'Pengajuan lembur berhasil dikirim.';
            }

            $this->attachActualAttendance([$overtime], (int) $employee->id_companies);

            return $this->successResponse($overtime, $message, 201);
        } catch (ValidationException $e) {
            return $this->errorResponse($e->getMessage(), $e->errors(), 422);
        }
    }

    public function updateRequest(UpdateOvertimeRequest $request, int|string $id): JsonResponse
    {
        $employee = $this->requireEmployee(404, $request);
        if ($employee instanceof JsonResponse) {
            return $employee;
        }

        $overtime = OvertimeRequest::where('id_companies', $employee->id_companies)->find($id);

        if (! $overtime) {
            return $this->errorResponse('Pengajuan lembur tidak ditemukan.', null, 404);
        }

        try {
            $updated = $this->overtimeService->updateOvertime(
                $overtime,
                $employee,
                $request->validated(),
                $request->file('attachment')
            );
            $this->attachActualAttendance([$updated], (int) $employee->id_companies);

            return $this->successResponse($updated, 'Pengajuan lembur berhasil diperbarui.');
        } catch (ValidationException $e) {
            return $this->errorResponse($e->getMessage(), $e->errors(), 422);
        }
    }

    public function cancelRequest(Request $request, int|string $id): JsonResponse
    {
        $employee = $this->requireEmployee(404, $request);
        if ($employee instanceof JsonResponse) {
            return $employee;
        }

        $overtime = OvertimeRequest::where('id_companies', $employee->id_companies)->find($id);

        if (! $overtime) {
            return $this->errorResponse('Pengajuan lembur tidak ditemukan.', null, 404);
        }

        try {
            $cancelled = $this->overtimeService->cancelOvertime(
                $overtime,
                $employee,
                $request->input('reason')
            );
            $this->attachActualAttendance([$cancelled], (int) $employee->id_companies);

            return $this->successResponse($cancelled, 'Pengajuan lembur berhasil dibatalkan.');
        } catch (ValidationException $e) {
            return $this->errorResponse($e->getMessage(), $e->errors(), 422);
        }
    }

    public function approvals(Request $request): JsonResponse
    {
        if ($deny = $this->authorizeRoles(self::APPROVER_ROLES, 'Akses ditolak. Anda tidak memiliki izin melihat daftar persetujuan lembur.', $request)) {
            return $deny;
        }

        $user = $this->currentUser($request);
        $query = OvertimeRequest::where('id_companies', $user->id_companies)
            ->with(['items', 'employee.user', 'employee.shift', 'approver']);

        if ($request->filled('status')) {
            $query->where('status', $request->input('status'));
        }

        if ($request->filled('date')) {
            $targetDate = $request->input('date');
            $query->where(function ($q) use ($targetDate) {
                $q->whereHas('items', function ($iq) use ($targetDate) {
                    $iq->where('date', $targetDate);
                })->orWhere(function ($legacy) use ($targetDate) {
                    $legacy->doesntHave('items')->where('date', $targetDate);
                });
            });
        }

        $perPage = (int) $request->input('per_page', 15);
        $approvals = $query->orderByDesc('id_overtime_requests')->paginate($perPage);
        $this->attachActualAttendance($approvals->getCollection(), (int) $user->id_companies);

        return $this->successResponse($approvals, 'Daftar pengajuan lembur untuk persetujuan berhasil diambil.');
    }

    public function takeApprovalAction(ApprovalActionRequest $request, int|string $id): JsonResponse
    {
        if ($deny = $this->authorizeRoles(self::APPROVER_ROLES, 'Akses ditolak. Anda tidak memiliki izin memproses persetujuan lembur.', $request)) {
            return $deny;
        }

        $user = $this->currentUser($request);
        $overtime = OvertimeRequest::where('id_companies', $user->id_companies)->find($id);

        if (! $overtime) {
            return $this->errorResponse('Pengajuan lembur tidak ditemukan.', null, 404);
        }

        try {
            $updated = $this->overtimeService->processApproval(
                $overtime,
                $user,
                $request->input('action'),
                $request->input('notes')
            );
            $this->attachActualAttendance([$updated], (int) $user->id_companies);

            return $this->successResponse($updated, 'Status pengajuan lembur berhasil diperbarui.');
        } catch (ValidationException $e) {
            return $this->errorResponse($e->getMessage(), $e->errors(), 422);
        }
    }
}
