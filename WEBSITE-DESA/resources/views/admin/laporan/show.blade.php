@extends('layouts.admin')

@section('title', 'Detail Pengaduan #' . $report->id)

@section('content')
    <!-- Back Button -->
    <div style="margin-bottom: 24px;">
        <a href="{{ route('admin.laporan.index') }}" style="color: var(--text-light); display: inline-flex; align-items: center; gap: 6px; font-weight: 500; text-decoration: none;">
            <svg xmlns="http://www.w3.org/2000/svg" width="16" height="16" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2"><path stroke-linecap="round" stroke-linejoin="round" d="M10.5 19.5L3 12m0 0l7.5-7.5M3 12h18" /></svg>
            Kembali ke Daftar Pengaduan
        </a>
    </div>

    <!-- Alert Success -->
    @if(session('success'))
        <div class="alert alert-success" style="margin-bottom: 24px; padding: 12px 20px; background-color: #d1fae5; border-left: 4px solid #10b981; color: #065f46; border-radius: 4px; font-weight: 600;">
            {{ session('success') }}
        </div>
    @endif

    <!-- Header -->
    <div class="page-header" style="margin-bottom: 32px;">
        <div class="page-title">
            <h1>Laporan Pengaduan #{{ $report->id }}</h1>
            <p>Tinjau detail pengaduan warga, lokasi GPS kejadian, foto bukti, dan kirim tanggapan resmi.</p>
        </div>
        <div>
            <span style="
                display: inline-block;
                padding: 6px 14px;
                font-size: 13px;
                font-weight: 700;
                border-radius: 9999px;
                text-transform: uppercase;
                letter-spacing: 0.5px;
                @if($report->status === 'Menunggu')
                    background-color: #fef3c7; color: #d97706;
                @elseif($report->status === 'Diproses')
                    background-color: #e0f2fe; color: #0284c7;
                @elseif($report->status === 'Selesai')
                    background-color: #dcfce7; color: #15803d;
                @else
                    background-color: #fee2e2; color: #b91c1c;
                @endif
            ">
                {{ $report->status }}
            </span>
        </div>
    </div>

    <div class="grid-2" style="grid-template-columns: 1.5fr 1fr; align-items: start; gap: 24px; display: grid;">
        <!-- LEFT COLUMN: DETAIL CONTENT -->
        <div>
            <!-- Detail Laporan -->
            <div class="detail-card" style="background: white; border: 1px solid var(--border-color); border-radius: 8px; margin-bottom: 24px; box-shadow: 0 1px 3px rgba(0,0,0,0.05);">
                <div class="detail-card-header" style="padding: 16px 24px; border-bottom: 1px solid var(--border-color); font-weight: 700; font-size: 15px; color: var(--text-dark);">
                    Isi Laporan Pengaduan
                </div>
                <div class="detail-card-body" style="padding: 24px;">
                    <div class="info-list-row" style="display: flex; justify-content: space-between; padding: 12px 0; border-bottom: 1px dashed var(--border-color);">
                        <div class="info-list-label" style="color: var(--text-light); font-weight: 500; font-size: 14px;">Judul Laporan</div>
                        <div class="info-list-value" style="font-weight: 700; color: var(--text-dark); font-size: 14px;">{{ $report->judul }}</div>
                    </div>
                    <div class="info-list-row" style="display: flex; justify-content: space-between; padding: 12px 0; border-bottom: 1px dashed var(--border-color);">
                        <div class="info-list-label" style="color: var(--text-light); font-weight: 500; font-size: 14px;">Pengadu (NIK)</div>
                        <div class="info-list-value" style="font-weight: 600; color: var(--text-dark); font-size: 14px;">
                            @if($report->resident)
                                {{ $report->resident->nama_lengkap }} ({{ $report->resident_nik }})
                            @else
                                <span style="color: #64748b; font-style: italic;">Warga Anonim / Tamu (Tanpa Login)</span>
                            @endif
                        </div>
                    </div>
                    <div class="info-list-row" style="display: flex; justify-content: space-between; padding: 12px 0; border-bottom: 1px dashed var(--border-color);">
                        <div class="info-list-label" style="color: var(--text-light); font-weight: 500; font-size: 14px;">Tanggal Lapor</div>
                        <div class="info-list-value" style="color: var(--text-dark); font-size: 14px;">{{ $report->created_at->translatedFormat('d F Y H:i') }}</div>
                    </div>
                    
                    <div style="margin-top: 24px;">
                        <h4 style="font-size: 13px; font-weight: 700; color: var(--text-light); text-transform: uppercase; letter-spacing: 0.5px; margin-bottom: 10px;">Deskripsi / Keluhan</h4>
                        <div style="font-size: 14px; color: var(--text-dark); line-height: 1.6; background-color: #f8fafc; padding: 16px; border-radius: 6px; border: 1px solid #e2e8f0;">
                            {!! nl2br(e($report->deskripsi)) !!}
                        </div>
                    </div>
                </div>
            </div>

            <!-- Lokasi GPS & Peta -->
            <div class="detail-card" style="background: white; border: 1px solid var(--border-color); border-radius: 8px; margin-bottom: 24px; box-shadow: 0 1px 3px rgba(0,0,0,0.05);">
                <div class="detail-card-header" style="padding: 16px 24px; border-bottom: 1px solid var(--border-color); font-weight: 700; font-size: 15px; color: var(--text-dark);">
                    Lokasi GPS Pengaduan
                </div>
                <div class="detail-card-body" style="padding: 24px;">
                    <div style="display: flex; align-items: center; justify-content: space-between; gap: 16px; margin-bottom: 20px;">
                        <div>
                            <div style="font-size: 12px; color: var(--text-light); margin-bottom: 4px;">Titik Koordinat</div>
                            <div style="font-family: monospace; font-size: 14px; font-weight: 600; color: var(--text-dark);">
                                {{ $report->latitude }}, {{ $report->longitude }}
                            </div>
                        </div>
                        <div>
                            <a href="https://www.google.com/maps/search/?api=1&query={{ $report->latitude }},{{ $report->longitude }}" target="_blank" class="btn btn-secondary btn-sm" style="display: inline-flex; align-items: center; gap: 8px; text-decoration: none; padding: 8px 16px; font-size: 13px; font-weight: 600;">
                                <svg xmlns="http://www.w3.org/2000/svg" width="16" height="16" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2"><path stroke-linecap="round" stroke-linejoin="round" d="M17.657 16.657L13.414 20.9a1.998 1.998 0 01-2.827 0l-4.244-4.243a8 8 0 1111.314 0z" /><path stroke-linecap="round" stroke-linejoin="round" d="M15 11a3 3 0 11-6 0 3 3 0 016 0z" /></svg>
                                Buka di Google Maps
                            </a>
                        </div>
                    </div>
                </div>
            </div>
        </div>

        <!-- RIGHT COLUMN: PHOTO & ACTION FORM -->
        <div>
            <!-- Bukti Foto -->
            <div class="detail-card" style="background: white; border: 1px solid var(--border-color); border-radius: 8px; margin-bottom: 24px; box-shadow: 0 1px 3px rgba(0,0,0,0.05);">
                <div class="detail-card-header" style="padding: 16px 24px; border-bottom: 1px solid var(--border-color); font-weight: 700; font-size: 15px; color: var(--text-dark);">
                    Foto Bukti Kejadian
                </div>
                <div class="detail-card-body" style="padding: 20px; text-align: center;">
                    @if($report->foto)
                        <a href="{{ asset(ltrim($report->foto, '/')) }}" target="_blank">
                            <img src="{{ asset(ltrim($report->foto, '/')) }}" alt="Foto Bukti Pengaduan Warga" style="max-width: 100%; height: auto; max-height: 250px; border-radius: 6px; border: 1px solid var(--border-color); object-fit: contain; box-shadow: 0 2px 4px rgba(0,0,0,0.05);">
                        </a>
                        <p style="font-size: 11px; color: var(--text-light); margin-top: 8px; font-style: italic;">Klik gambar untuk melihat resolusi penuh</p>
                    @else
                        <div style="padding: 40px 20px; background-color: #f8fafc; border-radius: 6px; border: 1px dashed var(--border-color); color: var(--text-light); font-size: 13px;">
                            <svg xmlns="http://www.w3.org/2000/svg" width="36" height="36" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="1.5" style="margin-bottom: 8px; color: #94a3b8;"><path stroke-linecap="round" stroke-linejoin="round" d="M2.25 15.75l5.159-5.159a2.25 2.25 0 013.182 0l5.159 5.159m-1.5-1.5l1.409-1.409a2.25 2.25 0 013.182 0l2.909 2.909m-18 3.75h16.5a1.5 1.5 0 001.5-1.5V6a1.5 1.5 0 00-1.5-1.5H3.75A1.5 1.5 0 002.25 6v12a1.5 1.5 0 001.5 1.5zm10.5-11.25h.008v.008h-.008V8.25zm.375 0a.375.375 0 11-.75 0 .375.375 0 01.75 0z" /></svg>
                            <br>Tidak ada foto lampiran
                        </div>
                    @endif
                </div>
            </div>

            <!-- Form Tindak Lanjut -->
            <div class="detail-card" style="background: white; border: 1px solid var(--border-color); border-radius: 8px; margin-bottom: 24px; box-shadow: 0 1px 3px rgba(0,0,0,0.05);">
                <div class="detail-card-header" style="padding: 16px 24px; border-bottom: 1px solid var(--border-color); font-weight: 700; font-size: 15px; color: var(--text-dark);">
                    Tindak Lanjut & Respon
                </div>
                <div class="detail-card-body" style="padding: 24px;">
                    <form action="{{ route('admin.laporan.status', $report->id) }}" method="POST">
                        @csrf
                        
                        <div style="margin-bottom: 20px;">
                            <label for="status" style="display: block; font-weight: 700; font-size: 13px; margin-bottom: 8px; color: var(--text-dark);">Ubah Status Laporan</label>
                            <select name="status" id="status" class="form-control" style="width: 100%; padding: 10px; border-radius: 6px; border: 1px solid var(--border-color); font-size: 14px; background: white;">
                                <option value="Menunggu" {{ $report->status === 'Menunggu' ? 'selected' : '' }}>Menunggu Verifikasi</option>
                                <option value="Diproses" {{ $report->status === 'Diproses' ? 'selected' : '' }}>Sedang Diproses</option>
                                <option value="Selesai" {{ $report->status === 'Selesai' ? 'selected' : '' }}>Selesai Ditangani</option>
                                <option value="Ditolak" {{ $report->status === 'Ditolak' ? 'selected' : '' }}>Ditolak / Tidak Valid</option>
                            </select>
                        </div>

                        <div style="margin-bottom: 20px;">
                            <label for="tanggapan" style="display: block; font-weight: 700; font-size: 13px; margin-bottom: 8px; color: var(--text-dark);">Berikan Tanggapan / Umpan Balik</label>
                            <textarea name="tanggapan" id="tanggapan" rows="6" class="form-control" style="width: 100%; padding: 10px; border-radius: 6px; border: 1px solid var(--border-color); font-size: 13px; line-height: 1.5; resize: vertical;" placeholder="Tuliskan respon resmi desa, misal: 'Aduan Anda telah dikonfirmasi dan petugas lapangan sedang menuju lokasi untuk perbaikan jalan...' ">{{ old('tanggapan', $report->tanggapan) }}</textarea>
                            <small style="color: var(--text-light); font-size: 11px; margin-top: 4px; display: block; line-height: 1.3;">
                                Tanggapan ini akan langsung muncul secara real-time pada aplikasi mobile warga yang melapor.
                            </small>
                        </div>

                        <button type="submit" class="btn btn-primary" style="width: 100%; padding: 12px; font-weight: bold; border-radius: 6px; font-size: 14px; display: flex; align-items: center; justify-content: center; gap: 8px;">
                            <svg xmlns="http://www.w3.org/2000/svg" width="16" height="16" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2"><path stroke-linecap="round" stroke-linejoin="round" d="M9 12l2 2 4-4m6 2a9 9 0 11-18 0 9 9 0 0118 0z" /></svg>
                            Simpan Tanggapan
                        </button>
                    </form>
                </div>
            </div>
        </div>
    </div>
@endsection
