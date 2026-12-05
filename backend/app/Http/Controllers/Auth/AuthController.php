<?php

namespace App\Http\Controllers\Auth;

use App\Http\Controllers\Controller;
use App\Http\Requests\Auth\LoginRequest;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Storage;

class AuthController extends Controller
{
    public function login(LoginRequest $request): JsonResponse
    {
        $user = User::where('email', $request->email)->first();

        if (! $user || ! Hash::check($request->password, $user->password)) {
            return $this->errorResponse('Email atau password salah.', null, 401);
        }

        if (! $user->is_active) {
            return $this->errorResponse('Akun Anda tidak aktif.', null, 403);
        }

        $user->load([
            'company',
            'employee.shift',
        ]);
        $token = $user->createToken('access_token')->plainTextToken;

        return $this->successResponse([
            'token' => $token,
            'access_token' => $token,
            'token_type' => 'Bearer',
            'user' => $user,
        ], 'Login berhasil.');
    }

    public function logout(Request $request): JsonResponse
    {
        $request->user()->currentAccessToken()->delete();

        return $this->successResponse(null, 'Logout berhasil.');
    }

    public function me(Request $request): JsonResponse
    {
        $user = $request->user()->load([
            'company',
            'employee.shift',
        ]);

        return $this->successResponse($user, 'Profil berhasil diambil.');
    }

    public function updateProfilePhoto(Request $request): JsonResponse
    {
        $request->validate([
            'photo' => ['required', 'image', 'mimes:jpg,jpeg,png,webp', 'max:2048'],
        ], [
            'photo.required' => 'Foto profil wajib dipilih.',
            'photo.image' => 'Berkas yang dipilih harus berupa gambar.',
            'photo.mimes' => 'Format foto harus JPG, PNG, atau WEBP.',
            'photo.max' => 'Ukuran foto profil maksimal 2 MB.',
        ]);

        $user = $request->user();
        $oldPath = $user->profile_photo_path;

        $folder = ($user->id_companies ?? 'global') . '/avatars';
        $newPath = $request->file('photo')->store($folder, 'public');

        $user->profile_photo_path = $newPath;
        $user->save();

        if (! empty($oldPath) && ! str_starts_with($oldPath, 'http') && Storage::disk('public')->exists($oldPath)) {
            Storage::disk('public')->delete($oldPath);
        }

        $user->load([
            'company',
            'employee.shift',
        ]);

        return $this->successResponse($user, 'Foto profil berhasil diperbarui.');
    }

    public function deleteProfilePhoto(Request $request): JsonResponse
    {
        $user = $request->user();
        $oldPath = $user->profile_photo_path;

        if (! empty($oldPath) && ! str_starts_with($oldPath, 'http') && Storage::disk('public')->exists($oldPath)) {
            Storage::disk('public')->delete($oldPath);
        }

        $user->profile_photo_path = null;
        $user->save();

        $user->load([
            'company',
            'employee.shift',
        ]);

        return $this->successResponse($user, 'Foto profil berhasil dihapus.');
    }
}
