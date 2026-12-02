<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Payroll\StorePayrollPeriodRequest;
use App\Models\Employee;
use App\Models\PayrollSlip;
use App\Services\Notification\NotificationService;
use App\Services\Payroll\PayrollCalculationService;
use App\Services\Payroll\PayrollPdfService;
use Carbon\Carbon;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\Storage;
use Symfony\Component\HttpFoundation\BinaryFileResponse;

class PayrollController extends Controller
{
    public function __construct(
        protected PayrollCalculationService $calculationService,
        protected PayrollPdfService $pdfService,
        protected NotificationService $notificationService
    ) {}

    protected function findPeriodRefSlip(int $companyId, int $id): PayrollSlip|JsonResponse
    {
        return PayrollSlip::where('id_companies', $companyId)->find($id)
            ?? $this->errorResponse('Periode penggajian tidak ditemukan.', null, 404);
    }

    protected function formatPeriodSummary(PayrollSlip $refSlip, ?string $status = null, array $extra = []): array
    {
        return array_merge([
            'id_payroll_periods' => $refSlip->id_payroll_slips,
            'name' => $refSlip->period_name,
            'start_date' => $refSlip->start_date?->format('Y-m-d'),
            'end_date' => $refSlip->end_date?->format('Y-m-d'),
            'payment_date' => $refSlip->payment_date?->format('Y-m-d'),
            'status' => $status ?? $refSlip->status,
        ], $extra);
    }

    public function periods(): JsonResponse
    {
        if ($deny = $this->authorizeRoles(self::ADMIN_ROLES, 'Akses ditolak. Hanya HR atau Owner yang dapat mengelola periode penggajian.')) {
            return $deny;
        }

        $periods = PayrollSlip::where('id_companies', $this->currentUser()->id_companies)
            ->select('period_name', 'start_date', 'end_date', 'payment_date', 'status')
            ->selectRaw('MIN(id_payroll_slips) as id_payroll_periods')
            ->selectRaw('COUNT(*) as total_slips')
            ->selectRaw('SUM(net_salary) as total_net_salary')
            ->selectRaw('MAX(created_at) as created_at')
            ->groupBy('period_name', 'start_date', 'end_date', 'payment_date', 'status')
            ->orderByDesc('start_date')
            ->get()
            ->map(fn ($period) => [
                'id_payroll_periods' => (int) $period->id_payroll_periods,
                'name' => $period->period_name,
                'start_date' => $period->start_date ? Carbon::parse($period->start_date)->format('Y-m-d') : null,
                'end_date' => $period->end_date ? Carbon::parse($period->end_date)->format('Y-m-d') : null,
                'payment_date' => $period->payment_date ? Carbon::parse($period->payment_date)->format('Y-m-d') : null,
                'status' => $period->status,
                'total_slips' => (int) $period->total_slips,
                'total_net_salary' => (float) $period->total_net_salary,
                'created_at' => $period->created_at ? Carbon::parse($period->created_at)->toIso8601String() : null,
            ]);

        return $this->successResponse($periods, 'Daftar periode penggajian berhasil diambil.');
    }

    public function storePeriod(StorePayrollPeriodRequest $request): JsonResponse
    {
        if ($deny = $this->authorizeRoles(self::ADMIN_ROLES, 'Akses ditolak. Hanya HR atau Owner yang dapat membuat periode penggajian.')) {
            return $deny;
        }

        $user = $this->currentUser();
        $name = trim($request->validated('name'));
        $startDate = $request->validated('start_date');
        $endDate = $request->validated('end_date');
        $paymentDate = $request->validated('payment_date');

        $nameExists = PayrollSlip::where('id_companies', $user->id_companies)
            ->whereRaw('LOWER(period_name) = ?', [strtolower($name)])
            ->exists();

        if ($nameExists) {
            return $this->errorResponse("Nama periode penggajian '{$name}' sudah digunakan. Silakan gunakan nama periode yang berbeda.", [
                'name' => ["Nama periode penggajian '{$name}' sudah digunakan."],
            ], 422);
        }

        $overlapSlip = PayrollSlip::where('id_companies', $user->id_companies)
            ->where(function ($q) use ($startDate, $endDate) {
                $q->where('start_date', '<=', $endDate)
                    ->where('end_date', '>=', $startDate);
            })
            ->first();

        if ($overlapSlip) {
            $slipStart = Carbon::parse($overlapSlip->start_date)->translatedFormat('d F Y');
            $slipEnd = Carbon::parse($overlapSlip->end_date)->translatedFormat('d F Y');

            return $this->errorResponse(
                "Rentang tanggal bertabrakan dengan periode penggajian '{$overlapSlip->period_name}' ({$slipStart} - {$slipEnd}). Periode penggajian tidak boleh berada pada tanggal yang sama.",
                [
                    'start_date' => ["Rentang tanggal bertabrakan dengan periode '{$overlapSlip->period_name}' ({$slipStart} - {$slipEnd})."],
                    'end_date' => ["Rentang tanggal bertabrakan dengan periode '{$overlapSlip->period_name}' ({$slipStart} - {$slipEnd})."],
                ],
                422
            );
        }

        $employees = Employee::where('id_companies', $user->id_companies)->get();

        $firstSlip = null;
        foreach ($employees as $employee) {
            $basicSalary = (float) ($employee->basic_salary ?? 0);
            $allowanceFixed = (float) ($employee->allowance_fixed ?? 0);

            $slip = PayrollSlip::create([
                'id_companies' => $user->id_companies,
                'id_employees' => $employee->id_employees,
                'period_name' => $name,
                'start_date' => $startDate,
                'end_date' => $endDate,
                'payment_date' => $paymentDate,
                'status' => 'draft',
                'basic_salary' => $basicSalary,
                'allowance_fixed' => $allowanceFixed,
                'overtime_pay' => 0,
                'deduction_late' => 0,
                'deduction_absence' => 0,
                'deduction_other' => 0,
                'net_salary' => $basicSalary + $allowanceFixed,
            ]);

            $firstSlip ??= $slip;
        }

        $periodData = [
            'id_payroll_periods' => $firstSlip ? $firstSlip->id_payroll_slips : 1,
            'name' => $name,
            'start_date' => $startDate,
            'end_date' => $endDate,
            'payment_date' => $paymentDate,
            'status' => 'draft',
        ];

        return $this->successResponse($periodData, 'Periode penggajian berhasil dibuka.', 201);
    }

    public function showPeriod(int $id): JsonResponse
    {
        if ($deny = $this->authorizeRoles(self::ADMIN_ROLES, 'Akses ditolak. Hanya HR atau Owner yang dapat melihat detail periode.')) {
            return $deny;
        }

        $companyId = $this->currentUser()->id_companies;
        $refSlip = $this->findPeriodRefSlip($companyId, $id);
        if ($refSlip instanceof JsonResponse) {
            return $refSlip;
        }

        $summary = PayrollSlip::where('id_companies', $companyId)
            ->where('period_name', $refSlip->period_name)
            ->selectRaw('COUNT(*) as total_slips')
            ->selectRaw('SUM(basic_salary + allowance_fixed + overtime_pay) as total_gross')
            ->selectRaw('SUM(deduction_late + deduction_absence + deduction_other) as total_deductions')
            ->selectRaw('SUM(net_salary) as total_net_salary')
            ->first();

        $data = $this->formatPeriodSummary($refSlip, null, [
            'total_slips' => (int) ($summary->total_slips ?? 0),
            'total_gross' => (float) ($summary->total_gross ?? 0),
            'total_deductions' => (float) ($summary->total_deductions ?? 0),
            'total_net_salary' => (float) ($summary->total_net_salary ?? 0),
            'created_at' => $refSlip->created_at?->toIso8601String(),
        ]);

        return $this->successResponse($data, 'Detail periode penggajian berhasil diambil.');
    }

    public function calculate(int $id): JsonResponse
    {
        if ($deny = $this->authorizeRoles(self::ADMIN_ROLES, 'Akses ditolak. Hanya HR atau Owner yang dapat menjalankan kalkulasi.')) {
            return $deny;
        }

        $refSlip = $this->findPeriodRefSlip($this->currentUser()->id_companies, $id);
        if ($refSlip instanceof JsonResponse) {
            return $refSlip;
        }

        $slips = $this->calculationService->calculate($refSlip);

        return $this->successResponse([
            'period' => $this->formatPeriodSummary($refSlip, 'calculated'),
            'slips_calculated' => $slips->count(),
            'total_net_salary' => (float) $slips->sum('net_salary'),
        ], 'Kalkulasi penggajian berhasil dilakukan.');
    }

    public function slips(int $id): JsonResponse
    {
        if ($deny = $this->authorizeRoles(self::ADMIN_ROLES, 'Akses ditolak. Hanya HR atau Owner yang dapat meninjau rincian slip.')) {
            return $deny;
        }

        $companyId = $this->currentUser()->id_companies;
        $refSlip = $this->findPeriodRefSlip($companyId, $id);
        if ($refSlip instanceof JsonResponse) {
            return $refSlip;
        }

        $slips = PayrollSlip::where('id_companies', $companyId)
            ->where('period_name', $refSlip->period_name)
            ->with(['employee.user'])
            ->get()
            ->map(fn ($slip) => [
                'id_payroll_slips' => $slip->id_payroll_slips,
                'id_payroll_periods' => $slip->id_payroll_slips,
                'id_employees' => $slip->id_employees,
                'employee' => [
                    'id_employees' => $slip->employee?->id_employees,
                    'name' => $slip->employee?->user?->name,
                    'nik' => $slip->employee?->nik,
                    'department' => $slip->employee?->department_name,
                    'job_position' => $slip->employee?->job_position_name,
                ],
                'basic_salary' => (float) $slip->basic_salary,
                'allowance_fixed' => (float) $slip->allowance_fixed,
                'overtime_pay' => (float) $slip->overtime_pay,
                'deduction_late' => (float) $slip->deduction_late,
                'deduction_absence' => (float) $slip->deduction_absence,
                'deduction_other' => (float) $slip->deduction_other,
                'net_salary' => (float) $slip->net_salary,
                'pdf_path' => $slip->pdf_path,
                'has_pdf' => ! empty($slip->pdf_path),
            ]);

        return $this->successResponse($slips, 'Rincian slip gaji berhasil diambil.');
    }

    public function finalize(int $id): JsonResponse
    {
        if ($deny = $this->authorizeRoles(self::ADMIN_ROLES, 'Akses ditolak. Hanya HR atau Owner yang dapat memfinalisasi periode.')) {
            return $deny;
        }

        $companyId = $this->currentUser()->id_companies;
        $refSlip = $this->findPeriodRefSlip($companyId, $id);
        if ($refSlip instanceof JsonResponse) {
            return $refSlip;
        }

        $count = $this->pdfService->finalizePeriod($refSlip);

        try {
            $this->notificationService->notifyCompanyUsers(
                $companyId,
                'payroll',
                'Slip Gaji Tersedia',
                "Slip gaji untuk periode {$refSlip->period_name} telah dirilis dan dapat diakses melalui portal atau aplikasi.",
                [
                    'url' => '/payroll',
                    'period_name' => $refSlip->period_name,
                    'status' => 'finalized',
                ]
            );
        } catch (\Throwable) {
            // Abaikan kegagalan notifikasi agar proses finalisasi gaji tetap berjalan lancar
        }

        return $this->successResponse([
            'period' => $this->formatPeriodSummary($refSlip, 'finalized'),
            'slips_finalized' => $count,
        ], 'Periode penggajian berhasil dikunci dan slip PDF telah dibuat.');
    }

    public function mySlips(): JsonResponse
    {
        $employee = $this->requireEmployee();
        if ($employee instanceof JsonResponse) {
            return $employee;
        }

        $slips = PayrollSlip::where('id_employees', $employee->id_employees)
            ->orderBy('id_payroll_slips', 'desc')
            ->get()
            ->map(fn ($slip) => [
                'id_payroll_slips' => $slip->id_payroll_slips,
                'id_payroll_periods' => $slip->id_payroll_slips,
                'period_name' => $slip->period_name,
                'payment_date' => $slip->payment_date?->format('Y-m-d'),
                'basic_salary' => (float) $slip->basic_salary,
                'allowance_fixed' => (float) $slip->allowance_fixed,
                'overtime_pay' => (float) $slip->overtime_pay,
                'deduction_late' => (float) $slip->deduction_late,
                'deduction_absence' => (float) $slip->deduction_absence,
                'deduction_other' => (float) $slip->deduction_other,
                'net_salary' => (float) $slip->net_salary,
                'pdf_path' => $slip->pdf_path,
                'status' => $slip->status,
            ]);

        return $this->successResponse($slips, 'Daftar slip gaji berhasil diambil.');
    }

    public function downloadMySlip(int $id): BinaryFileResponse|JsonResponse
    {
        $employee = $this->requireEmployee();
        if ($employee instanceof JsonResponse) {
            return $employee;
        }

        $slip = PayrollSlip::where('id_employees', $employee->id_employees)
            ->where('id_payroll_slips', $id)
            ->first();

        if (! $slip) {
            return $this->errorResponse('Slip gaji tidak ditemukan.', null, 404);
        }

        return $this->serveSlipPdf($slip);
    }

    protected function serveSlipPdf(PayrollSlip $slip): BinaryFileResponse|JsonResponse
    {
        if (empty($slip->pdf_path) || ! Storage::disk('public')->exists($slip->pdf_path)) {
            $this->pdfService->generateSlipPdf($slip);
            $slip->refresh();
        }

        $filePath = Storage::disk('public')->path($slip->pdf_path);

        if (! file_exists($filePath)) {
            return $this->errorResponse('Berkas slip gaji tidak ditemukan.', null, 404);
        }

        $periodName = preg_replace('/[^a-zA-Z0-9_-]/', '_', $slip->period_name ?? 'Gaji');
        $fileName = "Slip_Gaji_{$periodName}_{$slip->id_employees}.pdf";

        return response()->download($filePath, $fileName, [
            'Content-Type' => 'application/pdf',
        ]);
    }
}
