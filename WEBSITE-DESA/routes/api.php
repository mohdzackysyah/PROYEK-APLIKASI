<?php

use Illuminate\Support\Facades\Route;
use App\Http\Controllers\Api\ApiAuthController;
use App\Http\Controllers\Api\ApiPublicController;
use App\Http\Controllers\Api\ApiSuratController;
use App\Http\Controllers\Api\ApiLaporanController;

/*
|--------------------------------------------------------------------------
| API Routes
|--------------------------------------------------------------------------
*/

// ==========================================
// PUBLIC ROUTES (GUEST / NO LOGIN REQUIRED)
// ==========================================
Route::get('/home', [ApiPublicController::class, 'home']);
Route::get('/berita', [ApiPublicController::class, 'berita']);
Route::get('/berita/{slug}', [ApiPublicController::class, 'detailBerita']);
Route::get('/galeri', [ApiPublicController::class, 'galeri']);
Route::get('/profil', [ApiPublicController::class, 'profil']);
Route::get('/struktur', [ApiPublicController::class, 'struktur']);
Route::get('/statistik', [ApiPublicController::class, 'statistik']);

// Layanan Surat - Guest Mode
Route::post('/layanan/lacak', [ApiSuratController::class, 'lacak']);
Route::post('/layanan/store-guest', [ApiSuratController::class, 'store']); // Guest submission
Route::get('/layanan/download/{id}', [ApiSuratController::class, 'downloadFinal']); // Public download verified by NIK parameter
Route::get('/layanan/view/{id}', [ApiSuratController::class, 'viewFinal']); // Public inline view verified by NIK parameter

// Laporan/Pengaduan - Guest Mode
Route::post('/laporan-guest', [ApiLaporanController::class, 'store']);

// ==========================================
// AUTH ROUTES FOR RESIDENTS
// ==========================================
Route::post('/register', [ApiAuthController::class, 'register']);
Route::post('/login', [ApiAuthController::class, 'login']);

// ==========================================
// PROTECTED ROUTES (MEMBER ONLY - AUTH:SANCTUM)
// ==========================================
Route::middleware('auth:sanctum')->group(function () {
    // Auth & Profile Management
    Route::get('/user/profile', [ApiAuthController::class, 'profile']);
    Route::post('/logout', [ApiAuthController::class, 'logout']);

    // Layanan Surat - Member Mode
    Route::get('/layanan/history', [ApiSuratController::class, 'history']);
    Route::post('/layanan/store-member', [ApiSuratController::class, 'store']);

    // Laporan/Pengaduan Warga
    Route::get('/laporan', [ApiLaporanController::class, 'index']);
    Route::post('/laporan', [ApiLaporanController::class, 'store']);
    Route::get('/laporan/{id}', [ApiLaporanController::class, 'show']);
});

