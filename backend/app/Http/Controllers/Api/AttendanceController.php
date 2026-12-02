<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Attendance\ClockInRequest;
use App\Http\Requests\Attendance\ClockOutRequest;
use App\Services\Attendance\AttendanceService;
use Carbon\Carbon;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class AttendanceController extends Controller
{
    public function __construct(
        protected AttendanceService $attendanceService
    ) {}

    public function today(Request $request): JsonResponse
    {
        $employee = $this->requireEmployee(404, $request);
        if ($employee instanceof JsonResponse) {
            return $employee;
        }

        $date = $request->input('date', Carbon::today()->toDateString());
        $data = $this->attendanceService->getTodayAttendance($employee, $date);

        return $this->successResponse($data, 'Data presensi hari ini berhasil diambil.');
    }

    public function clockIn(ClockInRequest $request): JsonResponse
    {
        $employee = $this->requireEmployee(422, $request);
        if ($employee instanceof JsonResponse) {
            return $employee;
        }

        $attendance = $this->attendanceService->clockIn(
            $employee,
            $request->validated(),
            $request->file('photo')
        );

        return $this->successResponse($attendance, 'Clock-in berhasil.', 201);
    }

    public function clockOut(ClockOutRequest $request): JsonResponse
    {
        $employee = $this->requireEmployee(422, $request);
        if ($employee instanceof JsonResponse) {
            return $employee;
        }

        $attendance = $this->attendanceService->clockOut(
            $employee,
            $request->validated(),
            $request->file('photo')
        );

        return $this->successResponse($attendance, 'Clock-out berhasil.');
    }

    public function history(Request $request): JsonResponse
    {
        $employee = $this->requireEmployee(404, $request);
        if ($employee instanceof JsonResponse) {
            return $employee;
        }

        $perPage = (int) $request->input('per_page', 15);
        $history = $this->attendanceService->getHistory($employee, $request->all(), $perPage);

        return $this->successResponse($history, 'Riwayat presensi berhasil diambil.');
    }

    public function recap(Request $request): JsonResponse
    {
        if ($deny = $this->authorizeRoles(self::APPROVER_ROLES, 'Akses ditolak. Anda tidak memiliki izin melihat rekap presensi.', $request)) {
            return $deny;
        }

        $user = $this->currentUser($request);
        $companyId = $user->id_companies ?? (int) $request->input('id_companies', 1) ?: 1;
        $recap = $this->attendanceService->getRecapData($companyId, $request->input('date'), $request->input('month'));

        return $this->successResponse($recap, 'Rekap presensi berhasil diambil.');
    }
}
