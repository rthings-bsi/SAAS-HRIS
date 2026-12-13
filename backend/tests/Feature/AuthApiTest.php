<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class AuthApiTest extends TestCase
{
    use RefreshDatabase;

    public function test_register_company_endpoint_is_removed_for_single_company(): void
    {
        $response = $this->postJson('/api/v1/auth/register-company', [
            'company_name' => 'PT Any',
            'name' => 'User',
            'email' => 'user@any.com',
            'password' => 'password123',
        ]);

        $response->assertStatus(404);
    }

    public function test_login_successful(): void
    {
        $company = $this->createTenant(['name' => 'PT Maju Terus']);
        $this->createUser($company, 'owner', [
            'name' => 'Siti Aminah',
            'email' => 'siti@majuterus.com',
            'password' => 'secret123',
        ]);

        $response = $this->postJson('/api/v1/auth/login', [
            'email' => 'siti@majuterus.com',
            'password' => 'secret123',
        ]);

        $response->assertStatus(200)
            ->assertJson([
                'success' => true,
                'message' => 'Login berhasil.',
                'errors' => null,
            ])
            ->assertJsonStructure([
                'success',
                'message',
                'data' => [
                    'access_token',
                    'token_type',
                    'user' => [
                        'id_users',
                        'id_companies',
                        'name',
                        'email',
                        'role',
                        'company',
                    ],
                ],
                'errors',
            ]);
    }

    public function test_login_employee_eager_loads_employee_profile_and_relations(): void
    {
        $company = $this->createTenant([
            'name' => 'PT Solusi Digital',
            'latitude' => -6.200000,
            'longitude' => 106.816666,
            'radius_meters' => 50,
        ]);

        $user = $this->createUser($company, 'employee', [
            'name' => 'Ahmad Fauzi',
            'email' => 'ahmad.fauzi@solusidigital.co.id',
            'password' => 'password',
        ]);

        $this->createEmployee($company, $user, [
            'department_name' => 'IT',
            'job_position_name' => 'Software Engineer',
            'nik' => 'EMP-001',
            'phone' => '081234567801',
            'birth_date' => '1995-05-15',
            'hire_date' => '2023-01-10',
            'basic_salary' => 8000000.00,
            'allowance_fixed' => 1500000.00,
        ]);

        $response = $this->postJson('/api/v1/auth/login', [
            'email' => 'ahmad.fauzi@solusidigital.co.id',
            'password' => 'password',
        ]);

        $response->assertStatus(200)
            ->assertJson([
                'success' => true,
                'message' => 'Login berhasil.',
            ])
            ->assertJsonStructure([
                'data' => [
                    'user' => [
                        'id_users',
                        'name',
                        'email',
                        'role',
                        'company',
                        'employee' => [
                            'id_employees',
                            'nik',
                            'branch' => ['id_branches', 'name'],
                            'department' => ['id_departments', 'name'],
                            'job_position' => ['id_job_positions', 'name'],
                        ],
                    ],
                ],
            ]);
    }

    public function test_login_invalid_password(): void
    {
        $company = $this->createTenant(['name' => 'PT Maju Terus']);
        $this->createUser($company, 'owner', [
            'email' => 'siti@majuterus.com',
            'password' => 'secret123',
        ]);

        $response = $this->postJson('/api/v1/auth/login', [
            'email' => 'siti@majuterus.com',
            'password' => 'wrongpassword',
        ]);

        $response->assertStatus(401)
            ->assertJson([
                'success' => false,
                'message' => 'Email atau password salah.',
                'data' => null,
                'errors' => null,
            ]);
    }

    public function test_login_inactive_user(): void
    {
        $company = $this->createTenant(['name' => 'PT Maju Terus']);
        $this->createUser($company, 'employee', [
            'email' => 'nonaktif@majuterus.com',
            'password' => 'secret123',
            'is_active' => false,
        ]);

        $response = $this->postJson('/api/v1/auth/login', [
            'email' => 'nonaktif@majuterus.com',
            'password' => 'secret123',
        ]);

        $response->assertStatus(403)
            ->assertJson([
                'success' => false,
                'message' => 'Akun Anda tidak aktif.',
                'data' => null,
                'errors' => null,
            ]);
    }

    public function test_logout_successful(): void
    {
        $company = $this->createTenant(['name' => 'PT Maju Terus']);
        $user = $this->createUser($company, 'owner');
        $token = $user->createToken('access_token')->plainTextToken;

        $response = $this->withHeader('Authorization', 'Bearer ' . $token)
            ->postJson('/api/v1/auth/logout');

        $response->assertStatus(200)
            ->assertJson([
                'success' => true,
                'message' => 'Logout berhasil.',
                'data' => null,
                'errors' => null,
            ]);

        $this->assertCount(0, $user->fresh()->tokens);
    }

    public function test_get_me_successful(): void
    {
        $company = $this->createTenant(['name' => 'PT Maju Terus']);
        $user = $this->createUser($company, 'owner', ['email' => 'me@majuterus.com']);
        $token = $user->createToken('access_token')->plainTextToken;

        $response = $this->withHeader('Authorization', 'Bearer ' . $token)
            ->getJson('/api/v1/auth/me');

        $response->assertStatus(200)
            ->assertJson([
                'success' => true,
                'message' => 'Profil berhasil diambil.',
                'data' => [
                    'id_users' => $user->id_users,
                    'email' => 'me@majuterus.com',
                    'company' => [
                        'id_companies' => $company->id_companies,
                    ],
                ],
                'errors' => null,
            ]);
    }

    public function test_get_me_unauthenticated(): void
    {
        $response = $this->getJson('/api/v1/auth/me');

        $response->assertStatus(401)
            ->assertJson([
                'success' => false,
                'message' => 'Unauthenticated.',
                'data' => null,
                'errors' => null,
            ]);
    }

    public function test_user_can_upload_replace_and_delete_profile_photo(): void
    {
        Storage::fake('public');

        $company = $this->createTenant(['name' => 'PT Maju Terus']);
        $user = $this->createUser($company, 'employee', ['email' => 'avatar@majuterus.com']);
        $token = $user->createToken('access_token')->plainTextToken;

        // Upload first avatar
        $firstResponse = $this->withHeader('Authorization', 'Bearer ' . $token)
            ->post('/api/v1/auth/profile-photo', [
                'photo' => UploadedFile::fake()->image('avatar1.jpg', 300, 300),
            ], ['Accept' => 'application/json']);

        $firstResponse->assertStatus(200)
            ->assertJson([
                'success' => true,
                'message' => 'Foto profil berhasil diperbarui.',
            ]);

        $firstPath = $user->fresh()->profile_photo_path;
        $this->assertNotNull($firstPath);
        $this->assertTrue(Storage::disk('public')->exists($firstPath));
        $this->assertSame('/storage/' . $firstPath, $firstResponse->json('data.profile_photo_url'));

        // Replace avatar -> old file deleted cleanly
        $secondResponse = $this->withHeader('Authorization', 'Bearer ' . $token)
            ->post('/api/v1/auth/profile-photo', [
                'photo' => UploadedFile::fake()->image('avatar2.png', 300, 300),
            ], ['Accept' => 'application/json']);

        $secondResponse->assertStatus(200);
        $secondPath = $user->fresh()->profile_photo_path;
        $this->assertNotSame($firstPath, $secondPath);
        $this->assertFalse(Storage::disk('public')->exists($firstPath));
        $this->assertTrue(Storage::disk('public')->exists($secondPath));

        // Delete avatar
        $deleteResponse = $this->withHeader('Authorization', 'Bearer ' . $token)
            ->deleteJson('/api/v1/auth/profile-photo');

        $deleteResponse->assertStatus(200)
            ->assertJson([
                'success' => true,
                'message' => 'Foto profil berhasil dihapus.',
            ]);

        $this->assertNull($user->fresh()->profile_photo_path);
        $this->assertNull($deleteResponse->json('data.profile_photo_url'));
        $this->assertFalse(Storage::disk('public')->exists($secondPath));
    }

    public function test_upload_profile_photo_validates_image_file(): void
    {
        Storage::fake('public');

        $company = $this->createTenant(['name' => 'PT Maju Terus']);
        $user = $this->createUser($company, 'employee');
        $token = $user->createToken('access_token')->plainTextToken;

        $response = $this->withHeader('Authorization', 'Bearer ' . $token)
            ->post('/api/v1/auth/profile-photo', [
                'photo' => UploadedFile::fake()->create('document.pdf', 100, 'application/pdf'),
            ], ['Accept' => 'application/json']);

        $response->assertStatus(422)
            ->assertJsonValidationErrors(['photo']);
    }

    public function test_public_media_endpoint_serves_storage_file_with_cors_headers(): void
    {
        Storage::fake('public');

        $company = $this->createTenant(['name' => 'PT Maju Terus']);
        $user = $this->createUser($company, 'employee');
        $token = $user->createToken('access_token')->plainTextToken;

        $upload = $this->withHeader('Authorization', 'Bearer ' . $token)
            ->post('/api/v1/auth/profile-photo', [
                'photo' => UploadedFile::fake()->image('avatar.jpg', 200, 200),
            ], ['Accept' => 'application/json']);

        $upload->assertStatus(200);
        $path = $user->fresh()->profile_photo_path;

        $mediaResponse = $this->withHeader('Origin', 'http://localhost:5173')
            ->get('/api/v1/media/' . $path);

        $mediaResponse->assertStatus(200)
            ->assertHeader('Access-Control-Allow-Origin', '*');

        $this->get('/api/v1/media/../.env')->assertStatus(404);
        $this->get('/api/v1/media/1/avatars/nonexistent.jpg')->assertStatus(404);
    }
}
