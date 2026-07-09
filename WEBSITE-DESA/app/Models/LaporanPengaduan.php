<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class LaporanPengaduan extends Model
{
    use HasFactory;

    protected $table = 'laporan_pengaduans';

    protected $fillable = [
        'resident_nik',
        'judul',
        'deskripsi',
        'foto',
        'latitude',
        'longitude',
        'status',
        'tanggapan',
    ];

    public function resident()
    {
        return $this->belongsTo(Resident::class, 'resident_nik', 'nik');
    }
}
