<?php

use App\Http\Controllers\DashboardController;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Redis;
use Illuminate\Support\Facades\Route;

Route::get('/', [DashboardController::class, 'index'])->name('dashboard');
Route::redirect('/dashboard', '/');

Route::get('/health', function () {
    $status = [
        'status' => 'ok',
        'version' => config('app.version', env('APP_VERSION', 'dev-local')),
        'services' => [
            'database' => 'up',
            'redis' => 'up',
        ],
        'timestamp' => now()->toIso8601String(),
    ];

    $httpCode = 200;

    try {
        DB::connection()->getPdo();
    } catch (\Throwable $e) {
        $status['status'] = 'degraded';
        $status['services']['database'] = 'down';
        $httpCode = 503;
    }

    try {
        Redis::connection()->ping();
    } catch (\Throwable $e) {
        $status['status'] = 'degraded';
        $status['services']['redis'] = 'down';
        $httpCode = 503;
    }

    return response()->json($status, $httpCode);
});