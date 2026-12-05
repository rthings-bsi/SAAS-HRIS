<?php

namespace App\Services\Attendance;

use App\Exceptions\DomainException;
use App\Models\Attendance;
use App\Models\Employee;
use App\Models\Shift;
use Carbon\Carbon;
use Illuminate\Http\UploadedFile;

class AttendanceService
{
    public function getTodayAttendance(Employee $employee, string $date): array
    {
        $employee->loadMissing('company');
        $shift = $this->resolveShift($employee);

        $attendance = Attendance::where('id_employees', $employee->id_employees)
            ->whereDate('date', $date)
            ->first();

        return [
            'employee' => $employee,
            'branch' => $employee->branch,
            'shift' => $shift,
            'attendance' => $attendance,
        ];
    }

    public function resolveShift(Employee $employee): ?Shift
    {
        return $employee->shift
            ?? Shift::where('id_companies', $employee->id_companies)->orderBy('id_shifts', 'asc')->first();
    }

    protected function requireBranch(Employee $employee): object
    {
        $branch = $employee->branch;
        if (! $branch) {
            throw new DomainException('Karyawan belum memiliki kantor cabang penugasan.', 422);
        }

        return $branch;
    }

    protected function assertWithinGeofence(object $branch, float $latitude, float $longitude): int
    {
        $distance = GeofenceService::calculateDistanceInMeters(
            $latitude,
            $longitude,
            (float) $branch->latitude,
            (float) $branch->longitude
        );

        if ($distance > $branch->radius_meters) {
            throw new DomainException(
                'Jarak perangkat ' . round($distance) . 'm, melebihi batas radius kantor (' . $branch->radius_meters . 'm).',
                422
            );
        }

        return (int) round($distance);
    }

    public function clockIn(Employee $employee, array $data, ?UploadedFile $photo): Attendance
    {
        $branch = $this->requireBranch($employee);
        $distanceMeters = $this->assertWithinGeofence($branch, (float) $data['latitude'], (float) $data['longitude']);

        $deviceTime = ! empty($data['device_time'])
            ? Carbon::parse($data['device_time'])
            : Carbon::now();
        $date = $deviceTime->toDateString();

        $existingAttendance = Attendance::where('id_employees', $employee->id_employees)
            ->whereDate('date', $date)
            ->first();

        if ($existingAttendance && ! empty($existingAttendance->clock_in_time)) {
            throw new DomainException('Anda sudah melakukan clock-in hari ini.', 422);
        }

        if (! $photo) {
            throw new DomainException('Foto presensi wajib diunggah.', 422);
        }

        $photoPath = $photo->store("{$employee->id_companies}/attendances", 'public');

        $shift = $this->resolveShift($employee);
        $lateCalculation = $this->calculateLate($shift, $deviceTime, $date);

        return Attendance::updateOrCreate(
            [
                'id_companies' => $employee->id_companies,
                'id_employees' => $employee->id_employees,
                'date' => $date,
            ],
            [
                'clock_in_time' => $deviceTime->toTimeString(),
                'clock_in_latitude' => $data['latitude'],
                'clock_in_longitude' => $data['longitude'],
                'clock_in_photo_path' => $photoPath,
                'clock_in_distance_meters' => $distanceMeters,
                'status' => $lateCalculation['status'],
                'late_duration_minutes' => $lateCalculation['late_duration_minutes'],
            ]
        );
    }

    public function clockOut(Employee $employee, array $data, ?UploadedFile $photo = null): Attendance
    {
        $branch = $this->requireBranch($employee);

        $deviceTime = ! empty($data['device_time'])
            ? Carbon::parse($data['device_time'])
            : Carbon::now();
        $date = $deviceTime->toDateString();

        $attendance = Attendance::where('id_employees', $employee->id_employees)
            ->whereDate('date', $date)
            ->first();

        if (! $attendance || empty($attendance->clock_in_time)) {
            throw new DomainException('Presensi clock-in belum ditemukan untuk hari ini.', 422);
        }

        if (! empty($attendance->clock_out_time)) {
            throw new DomainException('Anda sudah melakukan clock-out hari ini.', 422);
        }

        $distanceMeters = $this->assertWithinGeofence($branch, (float) $data['latitude'], (float) $data['longitude']);

        $shift = $this->resolveShift($employee);
        $earlyLeaveMinutes = $this->calculateEarlyLeave($shift, $deviceTime, $date);

        $updateData = [
            'clock_out_time' => $deviceTime->toTimeString(),
            'clock_out_latitude' => $data['latitude'],
            'clock_out_longitude' => $data['longitude'],
            'clock_out_distance_meters' => $distanceMeters,
            'early_leave_minutes' => $earlyLeaveMinutes,
        ];

        if ($photo) {
            $updateData['clock_out_photo_path'] = $photo->store("{$employee->id_companies}/attendances", 'public');
        }

        $attendance->update($updateData);

        return $attendance;
    }

    public function calculateLate(?Shift $shift, Carbon $clockInTime, string $date): array
    {
        if (! $shift || empty($shift->start_time)) {
            return ['status' => 'on_time', 'late_duration_minutes' => 0];
        }

        $shiftStartTime = Carbon::parse($date . ' ' . $shift->start_time);
        $toleranceMinutes = (int) ($shift->late_tolerance_minutes ?? 0);
        $cutoffTime = $shiftStartTime->copy()->addMinutes($toleranceMinutes);

        if ($clockInTime->gt($cutoffTime)) {
            return [
                'status' => 'late',
                'late_duration_minutes' => (int) $shiftStartTime->diffInMinutes($clockInTime),
            ];
        }

        return ['status' => 'on_time', 'late_duration_minutes' => 0];
    }

    public function calculateEarlyLeave(?Shift $shift, Carbon $clockOutTime, string $date): int
    {
        if (! $shift || empty($shift->end_time)) {
            return 0;
        }

        $shiftEndTime = Carbon::parse($date . ' ' . $shift->end_time);

        if ($clockOutTime->lt($shiftEndTime)) {
            return (int) $clockOutTime->diffInMinutes($shiftEndTime);
        }

        return 0;
    }

    public function getHistory(Employee $employee, array $filters, int $perPage = 15)
    {
        $query = Attendance::where('id_employees', $employee->id_employees);

        if (! empty($filters['month'])) {
            $this->applyMonthFilter($query, (string) $filters['month'], $filters['year'] ?? null);
        } elseif (! empty($filters['start_date']) && ! empty($filters['end_date'])) {
            $query->whereBetween('date', [$filters['start_date'], $filters['end_date']]);
        } elseif (! empty($filters['start_date'])) {
            $query->where('date', '>=', $filters['start_date']);
        } elseif (! empty($filters['end_date'])) {
            $query->where('date', '<=', $filters['end_date']);
        }

        return $query->orderBy('date', 'desc')
            ->orderBy('id_attendances', 'desc')
            ->paginate($perPage);
    }

    private function applyMonthFilter($query, string $month, mixed $year = null): void
    {
        if (preg_match('/^(\d{4})-(\d{1,2})$/', $month, $matches)) {
            $prefix = sprintf('%04d-%02d', (int) $matches[1], (int) $matches[2]);
        } elseif (is_numeric($month)) {
            $resolvedYear = is_numeric($year) ? (int) $year : (int) now()->year;
            $prefix = sprintf('%04d-%02d', $resolvedYear, (int) $month);
        } else {
            $prefix = $month;
        }

        $query->where('date', 'like', "{$prefix}%");
    }

    public function getRecapData(int $companyId, ?string $date = null, ?string $month = null): array
    {
        $query = Attendance::where('id_companies', $companyId);

        if ($date) {
            $period = $date;
            $query->whereDate('date', $date);
        } elseif ($month) {
            $period = $month;
            $this->applyMonthFilter($query, $month);
        } else {
            $period = Carbon::today()->toDateString();
            $query->whereDate('date', $period);
        }

        $attendances = $query->with([
            'employee.user',
            'employee.company',
        ])->get();

        $totalEmployees = Employee::where('id_companies', $companyId)->count();
        $totalPresent = $attendances->count();
        $onTimeCount = $attendances->where('status', 'on_time')->count();
        $lateCount = $attendances->where('status', 'late')->count();
        $earlyLeaveCount = $attendances->filter(fn ($a) => $a->early_leave_minutes > 0 || $a->status === 'early_leave')->count();

        return [
            'period' => $period,
            'total_employees' => $totalEmployees,
            'total_present' => $totalPresent,
            'on_time' => $onTimeCount,
            'late' => $lateCount,
            'early_leave' => $earlyLeaveCount,
            'attendances' => $attendances,
        ];
    }
}
