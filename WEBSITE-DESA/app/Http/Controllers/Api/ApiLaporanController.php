<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Helpers\UploadHelper;
use App\Models\LaporanPengaduan;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Validator;

class ApiLaporanController extends Controller
{
    /**
     * Mendapatkan daftar laporan yang dibuat oleh warga yang login
     */
    public function index(Request $request)
    {
        $nik = $request->user()->nik;

        $laporan = LaporanPengaduan::where('resident_nik', $nik)
            ->orderBy('created_at', 'desc')
            ->get()
            ->map(function ($item) {
                if ($item->foto && !str_starts_with($item->foto, 'http')) {
                    // Jika disimpan sebagai public upload di public disk
                    $item->foto = url(ltrim($item->foto, '/'));
                }
                return $item;
            });

        return response()->json([
            'success' => true,
            'data' => $laporan
        ]);
    }

    /**
     * Membuat laporan pengaduan baru (Wajib Login)
     */
    public function store(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'judul' => 'required|string|max:255',
            'deskripsi' => 'required|string',
            'foto' => 'nullable|image|max:10240', // Max 10MB foto
            'latitude' => 'nullable|numeric',
            'longitude' => 'nullable|numeric',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'errors' => $validator->errors()
            ], 422);
        }

        $fotoPath = null;
        if ($request->hasFile('foto')) {
            // Upload secara publik agar bisa diakses langsung lewat URL
            $uploadResult = UploadHelper::processUpload(
                $request->file('foto'),
                ['jpg', 'jpeg', 'png', 'webp'],
                true, // Public disk
                'pengaduan' // Subfolder
            );

            if (!$uploadResult['success']) {
                return response()->json([
                    'success' => false,
                    'message' => 'Gagal mengunggah foto: ' . implode(' ', $uploadResult['errors'])
                ], 400);
            }
            $fotoPath = $uploadResult['path'];
        }

        $laporan = LaporanPengaduan::create([
            'resident_nik' => $request->user() ? $request->user()->nik : null,
            'judul' => $request->judul,
            'deskripsi' => $request->deskripsi,
            'foto' => $fotoPath,
            'latitude' => $request->latitude,
            'longitude' => $request->longitude,
            'status' => 'Menunggu',
        ]);

        if ($laporan->foto) {
            $laporan->foto = url(ltrim($laporan->foto, '/'));
        }

        return response()->json([
            'success' => true,
            'message' => 'Laporan pengaduan berhasil dikirim.',
            'data' => $laporan
        ], 201);
    }

    /**
     * Detail Laporan Pengaduan
     */
    public function show($id, Request $request)
    {
        $laporan = LaporanPengaduan::find($id);

        if (!$laporan) {
            return response()->json([
                'success' => false,
                'message' => 'Data laporan tidak ditemukan.'
            ], 404);
        }

        // Pastikan laporan milik warga yang bersangkutan
        if ($laporan->resident_nik !== $request->user()->nik) {
            return response()->json([
                'success' => false,
                'message' => 'Anda tidak memiliki otorisasi untuk mengakses laporan ini.'
            ], 403);
        }

        if ($laporan->foto && !str_starts_with($laporan->foto, 'http')) {
            $laporan->foto = url(ltrim($laporan->foto, '/'));
        }

        return response()->json([
            'success' => true,
            'data' => $laporan
        ]);
    }
}
