<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Helpers\UploadHelper;
use App\Models\Resident;
use App\Models\SuratRequest;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Facades\Validator;
use Illuminate\Support\Str;

class ApiSuratController extends Controller
{
    /**
     * Mengajukan surat baru (mendukung Member & Guest)
     */
    public function store(Request $request)
    {
        $isMember = $request->user() !== null;

        // 1. Tentukan validasi dasar
        $rules = [
            'jenis_surat' => 'required|in:domisili,sktm,pindah',
            'berkas_pendukung' => 'required|file',
        ];

        if ($isMember) {
            // Jika member, NIK diambil dari user login
            $nik = $request->user()->nik;
            $nama = $request->user()->nama_lengkap;
        } else {
            // Jika guest, NIK dan Nama harus diisi dan valid
            $rules['nik'] = 'required|numeric|digits:16';
            $rules['nama_lengkap'] = 'required|string|max:255';
            
            $nik = $request->nik;
            $nama = $request->nama_lengkap;
        }

        // 2. Tambahkan validasi sesuai jenis surat
        $type = $request->jenis_surat;
        if ($type === 'domisili') {
            $rules['keperluan'] = 'required|string|max:255';
            $rules['alamat_domisili'] = 'required|string';
        } elseif ($type === 'sktm') {
            $rules['keperluan'] = 'required|string|max:255';
            $rules['nama_sekolah_rs'] = 'required|string|max:255';
            $rules['penghasilan_orang_tua'] = 'required|numeric';
        } elseif ($type === 'pindah') {
            $rules['alamat_tujuan'] = 'required|string';
            $rules['rt_tujuan'] = 'required|numeric';
            $rules['rw_tujuan'] = 'required|numeric';
            $rules['dusun_tujuan'] = 'required|string|max:255';
            $rules['desa_tujuan'] = 'required|string|max:255';
            $rules['kecamatan_tujuan'] = 'required|string|max:255';
            $rules['kabupaten_tujuan'] = 'required|string|max:255';
            $rules['provinsi_tujuan'] = 'required|string|max:255';
            $rules['alasan_pindah'] = 'required|string|max:255';
        }

        $validator = Validator::make($request->all(), $rules);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'errors' => $validator->errors()
            ], 422);
        }

        // 3. Jika Guest, validasi apakah NIK terdaftar di desa
        if (!$isMember) {
            $residentExist = Resident::where('nik', $nik)->exists();
            if (!$residentExist) {
                return response()->json([
                    'success' => false,
                    'message' => 'NIK tidak terdaftar dalam database kependudukan desa.'
                ], 404);
            }
        }

        // 4. Unggah berkas menggunakan UploadHelper
        $uploadResult = UploadHelper::processUpload($request->file('berkas_pendukung'));
        if (!$uploadResult['success']) {
            return response()->json([
                'success' => false,
                'message' => implode(' ', $uploadResult['errors'])
            ], 400);
        }

        // 5. Filter form data
        $formData = [];
        if ($type === 'domisili') {
            $formData = $request->only(['keperluan', 'alamat_domisili']);
        } elseif ($type === 'sktm') {
            $formData = $request->only(['keperluan', 'nama_sekolah_rs', 'penghasilan_orang_tua']);
        } elseif ($type === 'pindah') {
            $formData = $request->only([
                'alamat_tujuan', 'rt_tujuan', 'rw_tujuan', 'dusun_tujuan',
                'desa_tujuan', 'kecamatan_tujuan', 'kabupaten_tujuan', 'provinsi_tujuan', 'alasan_pindah'
            ]);
        }

        // 6. Generate nomor pengajuan unik
        $year = date('Y');
        $randomHex = strtoupper(Str::random(6));
        $trackingCode = "DSA-{$year}-{$randomHex}";

        // 7. Simpan ke database
        $suratRequest = SuratRequest::create([
            'nomor_pengajuan' => $trackingCode,
            'nik' => $nik,
            'nama_lengkap' => $nama,
            'jenis_surat' => $type,
            'form_data' => $formData,
            'status' => 'menunggu_verifikasi',
            'berkas_pendukung' => $uploadResult['path'],
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Pengajuan surat berhasil dikirim.',
            'data' => [
                'nomor_pengajuan' => $trackingCode,
                'jenis_surat' => $type,
                'status' => $suratRequest->status_label,
            ]
        ], 201);
    }

    /**
     * Melacak Surat (Guest & Member)
     */
    public function lacak(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'kode_pelacakan' => 'required|string',
            'nik' => 'required|numeric|digits:16'
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'errors' => $validator->errors()
            ], 422);
        }

        $surat = SuratRequest::where('nomor_pengajuan', $request->kode_pelacakan)
            ->where('nik', $request->nik)
            ->first();

        if (!$surat) {
            return response()->json([
                'success' => false,
                'message' => 'Surat dengan nomor pengajuan dan NIK tersebut tidak ditemukan.'
            ], 404);
        }

        return response()->json([
            'success' => true,
            'data' => [
                'id' => $surat->id,
                'nomor_pengajuan' => $surat->nomor_pengajuan,
                'nomor_surat' => $surat->nomor_surat,
                'jenis_surat' => $surat->jenis_surat,
                'status' => $surat->status,
                'status_label' => $surat->status_label,
                'catatan_operator' => $surat->catatan_operator,
                'alasan_penolakan' => $surat->alasan_penolakan,
                'tanggal_pengajuan' => $surat->created_at->format('Y-m-d H:i:s'),
                'siap_download' => ($surat->status === 'selesai' && $surat->dokumen_final) ? true : false,
            ]
        ]);
    }

    /**
     * Mendapatkan riwayat pengajuan surat (Hanya untuk Member yang login)
     */
    public function history(Request $request)
    {
        $nik = $request->user()->nik;

        $requests = SuratRequest::where('nik', $nik)
            ->orderBy('created_at', 'desc')
            ->get()
            ->map(function($surat) {
                return [
                    'id' => $surat->id,
                    'nomor_pengajuan' => $surat->nomor_pengajuan,
                    'nomor_surat' => $surat->nomor_surat,
                    'jenis_surat' => $surat->jenis_surat,
                    'status' => $surat->status,
                    'status_label' => $surat->status_label,
                    'catatan_operator' => $surat->catatan_operator,
                    'alasan_penolakan' => $surat->alasan_penolakan,
                    'tanggal_pengajuan' => $surat->created_at->format('Y-m-d H:i:s'),
                    'siap_download' => ($surat->status === 'selesai' && $surat->dokumen_final) ? true : false,
                ];
            });

        return response()->json([
            'success' => true,
            'data' => $requests
        ]);
    }

    /**
     * Download Surat Final (.pdf)
     */
    public function downloadFinal($id, Request $request)
    {
        $surat = SuratRequest::find($id);

        if (!$surat) {
            return response()->json([
                'success' => false,
                'message' => 'Data pengajuan surat tidak ditemukan.'
            ], 404);
        }

        // Keamanan tambahan: periksa apakah surat ini milik user yang sedang mengakses (jika user login)
        // Jika tidak login (guest), verifikasi NIK dari parameter query
        if ($request->user()) {
            if ($surat->nik !== $request->user()->nik) {
                return response()->json([
                    'success' => false,
                    'message' => 'Anda tidak memiliki otorisasi untuk mengunduh dokumen ini.'
                ], 403);
            }
        } else {
            $nik = $request->query('nik');
            if ($surat->nik !== $nik) {
                return response()->json([
                    'success' => false,
                    'message' => 'Verifikasi NIK salah. Akses ditolak.'
                ], 403);
            }
        }

        if ($surat->status !== 'selesai' || !$surat->dokumen_final) {
            return response()->json([
                'success' => false,
                'message' => 'Dokumen surat belum siap diunduh.'
            ], 400);
        }

        $filePath = storage_path('app/private/' . $surat->dokumen_final);
        if (!file_exists($filePath)) {
            return response()->json([
                'success' => false,
                'message' => 'File surat tidak ditemukan di server.'
            ], 404);
        }

        return response()->download($filePath, 'Surat_Selesai_' . str_replace('/', '_', $surat->nomor_surat) . '.pdf');
    }

    /**
     * View Surat Final (.pdf) inline
     */
    public function viewFinal($id, Request $request)
    {
        $surat = SuratRequest::find($id);

        if (!$surat) {
            return response()->json([
                'success' => false,
                'message' => 'Data pengajuan surat tidak ditemukan.'
            ], 404);
        }

        // Keamanan tambahan
        if ($request->user()) {
            if ($surat->nik !== $request->user()->nik) {
                return response()->json([
                    'success' => false,
                    'message' => 'Anda tidak memiliki otorisasi untuk melihat dokumen ini.'
                ], 403);
            }
        } else {
            $nik = $request->query('nik');
            if ($surat->nik !== $nik) {
                return response()->json([
                    'success' => false,
                    'message' => 'Verifikasi NIK salah. Akses ditolak.'
                ], 403);
            }
        }

        if ($surat->status !== 'selesai' || !$surat->dokumen_final) {
            return response()->json([
                'success' => false,
                'message' => 'Dokumen surat belum siap.'
            ], 400);
        }

        $filePath = storage_path('app/private/' . $surat->dokumen_final);
        if (!file_exists($filePath)) {
            return response()->json([
                'success' => false,
                'message' => 'File surat tidak ditemukan di server.'
            ], 404);
        }

        return response()->file($filePath, [
            'Content-Type' => 'application/pdf',
            'Content-Disposition' => 'inline; filename="Surat_Selesai_' . str_replace('/', '_', $surat->nomor_surat) . '.pdf"'
        ]);
    }
}
