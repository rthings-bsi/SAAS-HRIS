<?php

use App\Http\Controllers\Api\LeaveController;
use Illuminate\Support\Facades\Route;

Route::middleware('auth:sanctum')->group(function () {
    foreach (['leave', 'leaves'] as $prefix) {
        Route::prefix($prefix)->group(function () {
            Route::get('types', [LeaveController::class, 'types']);
            Route::get('balance', [LeaveController::class, 'balance']);
            Route::get('my-requests', [LeaveController::class, 'myRequests']);
            Route::post('request', [LeaveController::class, 'applyLeave']);
            Route::get('approvals', [LeaveController::class, 'approvals']);
        });
    }

    Route::post('leave/types', [LeaveController::class, 'storeType']);
    Route::post('leave/approvals/{id}/action', [LeaveController::class, 'takeApprovalAction']);
    Route::post('leaves/{id}/action', [LeaveController::class, 'takeApprovalAction']);
});
