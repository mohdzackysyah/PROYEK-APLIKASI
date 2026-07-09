@extends('layouts.admin')

@section('title', 'Daftar Pengaduan Warga')

@section('content')
    <!-- Header -->
    <div class="page-header">
        <div class="page-title">
            <h1>Manajemen Pengaduan Warga</h1>
            <p>Pantau laporan keluhan infrastruktur dan layanan, berikan tanggapan, serta tindak lanjuti aduan warga.</p>
        </div>
    </div>

    <!-- Stats Cards Summary -->
    @php
        $stats = [
            'total' => \App\Models\LaporanPengaduan::count(),
            'menunggu' => \App\Models\LaporanPengaduan::where('status', 'Menunggu')->count(),
            'proses' => \App\Models\LaporanPengaduan::where('status', 'Diproses')->count(),
            'selesai' => \App\Models\LaporanPengaduan::where('status', 'Selesai')->count(),
        ];
    @endphp
    <div class="stats-grid">
        <div class="stat-card" style="border-left: 4px solid var(--primary-color);">
            <h3>Total Pengaduan</h3>
            <div class="stat-card-value">{{ $stats['total'] }}</div>
        </div>
        <div class="stat-card" style="border-left: 4px solid #d97706;">
            <h3>Menunggu Respon</h3>
            <div class="stat-card-value" style="color: #d97706;">{{ $stats['menunggu'] }}</div>
        </div>
        <div class="stat-card" style="border-left: 4px solid #0284c7;">
            <h3>Sedang Diproses</h3>
            <div class="stat-card-value" style="color: #0284c7;">{{ $stats['proses'] }}</div>
        </div>
        <div class="stat-card" style="border-left: 4px solid #059669;">
            <h3>Selesai Ditangani</h3>
            <div class="stat-card-value" style="color: #059669;">{{ $stats['selesai'] }}</div>
        </div>
    </div>

    <!-- Table Card -->
    <div class="table-card">
        <div class="table-header">
            <h3 style="font-size: 16px; font-weight: 700;">Daftar Pengaduan Masuk</h3>
            
            <!-- Filters -->
            <form action="{{ route('admin.laporan.index') }}" method="GET" class="table-filter-form">
                <select name="status" class="form-control" style="width: 180px; padding: 6px 12px; font-size: 13px;" onchange="this.form.submit()">
                    <option value="">Semua Status</option>
                    <option value="Menunggu" {{ request('status') === 'Menunggu' ? 'selected' : '' }}>Menunggu</option>
                    <option value="Diproses" {{ request('status') === 'Diproses' ? 'selected' : '' }}>Diproses</option>
                    <option value="Selesai" {{ request('status') === 'Selesai' ? 'selected' : '' }}>Selesai</option>
                    <option value="Ditolak" {{ request('status') === 'Ditolak' ? 'selected' : '' }}>Ditolak</option>
                </select>
                <input 
                    type="text" 
                    name="search" 
                    value="{{ request('search') }}" 
                    placeholder="Cari judul, deskripsi, NIK..." 
                    class="form-control"
                    style="width: 220px; padding: 6px 12px; font-size: 13px;"
                >
                <button type="submit" class="btn btn-primary btn-sm" style="display: inline-flex; align-items: center; gap: 6px;">
                    <svg xmlns="http://www.w3.org/2000/svg" width="12" height="12" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2.5"><path stroke-linecap="round" stroke-linejoin="round" d="M21 21l-5.197-5.197m0 0A7.5 7.5 0 105.196 5.196a7.5 7.5 0 0010.637 10.637z" /></svg>
                    Filter
                </button>
                @if(request('status') || request('search'))
                    <a href="{{ route('admin.laporan.index') }}" class="btn btn-secondary btn-sm" style="display: inline-flex; align-items: center; gap: 6px;">
                        <svg xmlns="http://www.w3.org/2000/svg" width="12" height="12" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2"><path stroke-linecap="round" stroke-linejoin="round" d="M16.023 9.348h4.992v-.001M2.985 19.644v-4.992m0 0h4.992m-4.993 0l3.181 3.183a8.25 8.25 0 0013.803-3.7M4.031 9.865a8.25 8.25 0 0113.803-3.7l3.181 3.182m0-4.991v4.99" /></svg>
                        Reset
                    </a>
                @endif
            </form>
        </div>

        <div class="table-container">
            <table class="data-table">
                <thead>
                    <tr>
                        <th>ID</th>
                        <th>Pengadu / NIK</th>
                        <th>Judul Laporan</th>
                        <th>Tanggal Lapor</th>
                        <th>Status</th>
                        <th>Aksi</th>
                    </tr>
                </thead>
                <tbody>
                    @forelse($reports as $rep)
                        <tr>
                            <td style="font-family: monospace; font-weight: 700; color: var(--primary-color);">#{{ $rep->id }}</td>
                            <td>
                                @if($rep->resident)
                                    <div style="font-weight: 600;">{{ $rep->resident->nama_lengkap }}</div>
                                    <small style="color: var(--text-light);">NIK: {{ $rep->resident_nik }}</small>
                                @else
                                    <div style="font-weight: 600; color: #64748b;">Warga Anonim / Tamu</div>
                                    <small style="color: #94a3b8; font-style: italic;">Tanpa Login</small>
                                @endif
                            </td>
                            <td style="font-weight: 600; max-width: 250px; overflow: hidden; text-overflow: ellipsis; white-space: nowrap;">
                                {{ $rep->judul }}
                            </td>
                            <td>{{ $rep->created_at->translatedFormat('d M Y H:i') }}</td>
                            <td>
                                <span style="
                                    display: inline-block;
                                    padding: 4px 10px;
                                    font-size: 11px;
                                    font-weight: 700;
                                    border-radius: 9999px;
                                    text-transform: uppercase;
                                    letter-spacing: 0.5px;
                                    @if($rep->status === 'Menunggu')
                                        background-color: #fef3c7; color: #d97706;
                                    @elseif($rep->status === 'Diproses')
                                        background-color: #e0f2fe; color: #0284c7;
                                    @elseif($rep->status === 'Selesai')
                                        background-color: #dcfce7; color: #15803d;
                                    @else
                                        background-color: #fee2e2; color: #b91c1c;
                                    @endif
                                ">
                                    {{ $rep->status }}
                                </span>
                            </td>
                            <td>
                                <a href="{{ route('admin.laporan.show', $rep->id) }}" class="btn btn-secondary btn-sm" style="padding: 4px 10px; font-size: 12px; display: inline-flex; align-items: center; gap: 6px;">
                                    Detail
                                    <svg xmlns="http://www.w3.org/2000/svg" width="12" height="12" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2"><path stroke-linecap="round" stroke-linejoin="round" d="M13.5 4.5L21 12m0 0l-7.5 7.5M21 12H3" /></svg>
                                </a>
                            </td>
                        </tr>
                    @empty
                        <tr>
                            <td colspan="6" style="text-align: center; color: var(--text-light); padding: 40px;">
                                Tidak ada laporan pengaduan warga yang ditemukan.
                            </td>
                        </tr>
                    @endforelse
                </tbody>
            </table>
        </div>

        <!-- Pagination -->
        @if($reports->total() > $reports->perPage())
            <div style="padding: 20px 24px; border-top: 1px solid var(--border-color); display: flex; justify-content: center;">
                {{ $reports->appends(request()->input())->links('vendor.pagination.simple-default') }}
            </div>
        @endif
    </div>
@endsection
