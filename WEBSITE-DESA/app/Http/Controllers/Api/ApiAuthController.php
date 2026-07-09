<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Resident;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Validator;

class ApiAuthController extends Controller
{
    /**
     * Registrasi Akun Warga (Membuat Password Pertama Kali)
     */
    public function register(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'nik' => 'required|string|digits:16',
            'tanggal_lahir' => 'required|date_format:Y-m-d',
            'password' => 'required|string|min:6|confirmed',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'errors' => $validator->errors()
            ], 422);
        }

        // Cari data penduduk berdasarkan NIK
        $resident = Resident::where('nik', $request->nik)->first();

        if (!$resident) {
            return response()->json([
                'success' => false,
                'message' => 'NIK tidak terdaftar dalam sistem kependudukan desa.'
            ], 404);
        }

        // Validasi kesesuaian Tanggal Lahir untuk memastikan keaslian warga
        if ($resident->tanggal_lahir !== $request->tanggal_lahir) {
            return response()->json([
                'success' => false,
                'message' => 'Validasi tanggal lahir salah. Data tidak cocok.'
            ], 400);
        }

        // Periksa apakah akun warga sudah memiliki password (terdaftar)
        if ($resident->password) {
            return response()->json([
                'success' => false,
                'message' => 'Akun warga dengan NIK ini sudah terdaftar. Silakan langsung login.'
            ], 400);
        }

        // Update password warga
        $resident->password = Hash::make($request->password);
        $resident->save();

        return response()->json([
            'success' => true,
            'message' => 'Akun warga berhasil didaftarkan. Silakan login.'
        ]);
    }

    /**
     * Login Warga (NIK + Password)
     */
    public function login(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'nik' => 'required|string|digits:16',
            'password' => 'required|string',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'errors' => $validator->errors()
            ], 422);
        }

        $resident = Resident::where('nik', $request->nik)->first();

        if (!$resident || !$resident->password || !Hash::check($request->password, $resident->password)) {
            return response()->json([
                'success' => false,
                'message' => 'NIK atau Password salah.'
            ], 401);
        }

        // Buat token Sanctum
        $token = $resident->createToken('mobile-token')->plainTextToken;

        return response()->json([
            'success' => true,
            'message' => 'Login berhasil.',
            'token' => $token,
            'resident' => [
                'nik' => $resident->nik,
                'nama_lengkap' => $resident->nama_lengkap,
                'rt' => $resident->rt,
                'rw' => $resident->rw,
            ]
        ]);
    }

    /**
     * Get Profil Warga yang sedang login
     */
    public function profile(Request $request)
    {
        $resident = $request->user();

        return response()->json([
            'success' => true,
            'resident' => $resident
        ]);
    }

    /**
     * Logout Warga (Hapus Token)
     */
    public function logout(Request $request)
    {
        $request->user()->currentAccessToken()->delete();

        return response()->json([
            'success' => true,
            'message' => 'Logout berhasil.'
        ]);
    }
}
