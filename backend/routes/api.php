
<?php

use Illuminate\Support\Facades\Route;

use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\CourseController;
use App\Http\Controllers\Api\DashboardController;
use App\Http\Controllers\Api\ScheduleController;
use App\Http\Controllers\Api\CourseScheduleController;
use App\Http\Controllers\Api\MaterialController;
use App\Http\Controllers\Api\InvoiceController;
use App\Http\Controllers\Api\AttendanceController;
use App\Http\Controllers\Api\EvaluationController;
use App\Http\Controllers\Api\ChatController;
use App\Http\Controllers\Api\ParentController;

// ==========================================
// AUTHENTICATION
// ==========================================
Route::prefix('auth')->group(function () {
    Route::post('/register', [AuthController::class, 'register']);
    Route::post('/login', [AuthController::class, 'login']);

    Route::middleware('auth:sanctum')->group(function () {
        Route::get('/me', [AuthController::class, 'me']);
        Route::post('/logout', [AuthController::class, 'logout']);
    });
});

// ==========================================
// PUBLIC ROUTES
// ==========================================
Route::get('/courses', [CourseController::class, 'index']);

// ==========================================
// PROTECTED ROUTES
// ==========================================
Route::middleware('auth:sanctum')->group(function () {

    // Dashboard
    Route::get('/dashboard', DashboardController::class);

    // Instructor - Students
    Route::get('/instructor/students', [DashboardController::class, 'students']);

    // Parent
    Route::post('/parents/link', [ParentController::class, 'link']);
    Route::get('/parents/children', [ParentController::class, 'children']);

    // Individual Student Schedules
    Route::apiResource('schedules', ScheduleController::class);

    // General Course Schedules
    Route::get('/course-schedules', [CourseScheduleController::class, 'index']);
    Route::post('/course-schedules', [CourseScheduleController::class, 'store']);
    Route::put('/course-schedules/{courseSchedule}', [CourseScheduleController::class, 'update']);
    Route::delete('/course-schedules/{courseSchedule}', [CourseScheduleController::class, 'destroy']);

    // Materials
    Route::get('/materials/{material}/download', [MaterialController::class, 'download']);
    Route::apiResource('materials', MaterialController::class)
        ->only(['index', 'store', 'show', 'update', 'destroy']);

    // Invoices
    Route::get('/invoices', [InvoiceController::class, 'index']);
    Route::get('/invoices/{invoice}', [InvoiceController::class, 'show']);
    Route::post('/invoices/{invoice}/simulate-payment', [InvoiceController::class, 'simulatePayment']);

    // Attendance
    Route::get('/attendance', [AttendanceController::class, 'index']);
    Route::post('/attendance', [AttendanceController::class, 'store']);

    // Evaluations
    Route::get('/evaluations', [EvaluationController::class, 'index']);
    Route::post('/evaluations', [EvaluationController::class, 'store']);

    // Chats
    Route::get('/chats/{student}', [ChatController::class, 'index']);
    Route::post('/chats/{student}/messages', [ChatController::class, 'store']);
});
