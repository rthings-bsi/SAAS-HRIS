<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Company;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class CompanyProfileController extends Controller
{
    protected function resolveCompany(string $defaultName = 'PT. Steel Pipe Industry Of Indonesia'): Company
    {
        return Company::find(1) ?? Company::firstOrCreate(
            ['id_companies' => 1],
            ['name' => $defaultName]
        );
    }

    public function show(): JsonResponse
    {
        return $this->successResponse($this->resolveCompany(), 'Profil perusahaan berhasil diambil.');
    }

    public function update(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'name' => 'required|string|max:255',
            'industry' => 'nullable|string|max:255',
            'email' => 'nullable|email|max:255',
            'website' => 'nullable|string|max:255',
            'phone' => 'nullable|string|max:50',
            'address' => 'nullable|string|max:500',
            'director_name' => 'nullable|string|max:255',
            'hr_manager_name' => 'nullable|string|max:255',
        ]);

        $company = $this->resolveCompany($validated['name']);
        $company->update($validated);

        return $this->successResponse($company, 'Profil perusahaan berhasil diperbarui.');
    }
}
