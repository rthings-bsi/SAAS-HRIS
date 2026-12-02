<?php

namespace App\Http\Controllers;

use App\Models\Employee;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

abstract class Controller
{
    protected const ADMIN_ROLES = ['owner', 'hr', 'superadmin'];
    protected const APPROVER_ROLES = ['owner', 'hr', 'manager', 'superadmin'];

    protected function successResponse(mixed $data = null, string $message = 'Operasi berhasil', int $status = 200): JsonResponse
    {
        return response()->json([
            'success' => true,
            'message' => $message,
            'data' => $data,
            'errors' => null,
        ], $status);
    }

    protected function errorResponse(string $message = 'Terjadi kesalahan', mixed $errors = null, int $status = 400): JsonResponse
    {
        return response()->json([
            'success' => false,
            'message' => $message,
            'data' => null,
            'errors' => $errors,
        ], $status);
    }

    protected function currentUser(?Request $request = null): ?User
    {
        /** @var User|null */
        return $request ? $request->user() : auth()->user();
    }

    protected function authorizeRoles(array $roles, string $message, ?Request $request = null): ?JsonResponse
    {
        if (! in_array($this->currentUser($request)?->role, $roles, true)) {
            return $this->errorResponse($message, null, 403);
        }

        return null;
    }

    protected function requireEmployee(int $status = 404, ?Request $request = null): Employee|JsonResponse
    {
        return $this->currentUser($request)?->employee
            ?? $this->errorResponse('Profil karyawan tidak ditemukan.', null, $status);
    }
}
