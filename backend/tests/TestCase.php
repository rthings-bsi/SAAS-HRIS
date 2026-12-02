<?php

namespace Tests;

use App\Models\Company;
use App\Models\Employee;
use App\Models\User;
use Illuminate\Foundation\Testing\TestCase as BaseTestCase;

abstract class TestCase extends BaseTestCase
{
    private static int $fixtureCounter = 0;

    protected function createTenant(array $overrides = []): Company
    {
        $n = ++self::$fixtureCounter;

        return Company::create(array_merge([
            'name' => "PT Tenant {$n}",
            'email' => "info{$n}@tenant.test",
            'latitude' => -6.2088,
            'longitude' => 106.8456,
            'radius_meters' => 100,
        ], $overrides));
    }

    protected function createUser(Company $company, string $role = 'employee', array $overrides = []): User
    {
        $n = ++self::$fixtureCounter;

        return User::create(array_merge([
            'id_companies' => $company->id_companies,
            'name' => ucfirst($role) . " {$n}",
            'email' => "{$role}{$n}@tenant.test",
            'password' => 'password123',
            'role' => $role,
            'is_active' => true,
        ], $overrides));
    }

    protected function createEmployee(Company $company, User $user, array $overrides = []): Employee
    {
        $n = ++self::$fixtureCounter;

        return Employee::create(array_merge([
            'id_companies' => $company->id_companies,
            'id_users' => $user->id_users,
            'nik' => sprintf('EMP-%03d', $n),
            'gender' => 'male',
            'hire_date' => '2024-01-01',
            'employment_status' => 'permanent',
        ], $overrides));
    }
}
