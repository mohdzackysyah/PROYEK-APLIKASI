<?php

namespace App\Http\Controllers;

use App\Models\LaporanPengaduan;
use Illuminate\Http\Request;

class LaporanController extends Controller
{
    /**
     * Tampilkan daftar semua laporan pengaduan masuk dengan pencarian & filter
     */
    public function index(Request $request)
    {
        $query = LaporanPengaduan::with('resident');

        // Filter Status
        if ($request->filled('status')) {
            $query->where('status', $request->status);
        }

        // Filter Pencarian
        if ($request->filled('search')) {
            $search = $request->search;
            $query->where(function ($q) use ($search) {
                $q->where('judul', 'like', "%{$search}%")
                  ->where('deskripsi', 'like', "%{$search}%")
                  ->orWhere('resident_nik', 'like', "%{$search}%")
                  ->orWhereHas('resident', function ($qr) use ($search) {
                      $qr->where('nama_lengkap', 'like', "%{$search}%");
                  });
            });
        }

        $reports = $query->orderBy('created_at', 'desc')->paginate(10);

        return view('admin.laporan.index', compact('reports'));
    }

    /**
     * Tampilkan detail dari sebuah laporan pengaduan
     */
    public function show($id)
    {
        $report = LaporanPengaduan::with('resident')->findOrFail($id);

        return view('admin.laporan.show', compact('report'));
    }

    /**
     * Proses pembaruan status dan tanggapan laporan oleh perangkat desa
     */
    public function updateStatus(Request $request, $id)
    {
        $report = LaporanPengaduan::findOrFail($id);

        $request->validate([
            'status' => 'required|in:Menunggu,Diproses,Selesai,Ditolak',
            'tanggapan' => 'nullable|string',
        ]);

        $report->update([
            'status' => $request->status,
            'tanggapan' => $request->tanggapan,
        ]);

        return redirect()->route('admin.laporan.show', $id)
            ->with('success', 'Status pengaduan warga berhasil diperbarui.');
    }
}
