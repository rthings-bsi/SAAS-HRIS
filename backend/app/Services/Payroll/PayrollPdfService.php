<?php

namespace App\Services\Payroll;

use App\Exceptions\DomainException;
use App\Models\PayrollSlip;
use Barryvdh\DomPDF\Facade\Pdf;
use Illuminate\Support\Facades\Storage;

class PayrollPdfService
{
    public function generateSlipPdf(PayrollSlip $slip): string
    {
        $slip->loadMissing([
            'employee.user',
            'company',
        ]);

        $pdf = Pdf::loadView('pdf.payslip', [
            'slip' => $slip,
            'company' => $slip->company,
            'period' => $slip->payroll_period,
            'employee' => $slip->employee,
        ]);

        $pdf->setPaper('a4', 'portrait');

        $relativePath = "{$slip->id_companies}/payroll/{$slip->id_payroll_slips}/slip_{$slip->id_employees}.pdf";

        Storage::disk('public')->put($relativePath, $pdf->output());

        $slip->update(['pdf_path' => $relativePath]);

        return $relativePath;
    }

    public function finalizePeriod(object $period): int
    {
        $status = $period->status ?? 'calculated';
        if ($status === 'finalized') {
            throw new DomainException('Periode penggajian sudah difinalisasi sebelumnya.', 422);
        }

        $periodName = $period->period_name ?? $period->name ?? '';
        $companyId = (int) $period->id_companies;

        $slips = PayrollSlip::where('id_companies', $companyId)
            ->when($periodName, fn ($q) => $q->where('period_name', $periodName))
            ->get();

        if ($slips->isEmpty()) {
            throw new DomainException('Tidak ada slip gaji dalam periode ini. Jalankan kalkulasi terlebih dahulu.', 422);
        }

        $count = 0;
        foreach ($slips as $slip) {
            $this->generateSlipPdf($slip);
            $slip->update(['status' => 'finalized']);
            $count++;
        }

        return $count;
    }
}
