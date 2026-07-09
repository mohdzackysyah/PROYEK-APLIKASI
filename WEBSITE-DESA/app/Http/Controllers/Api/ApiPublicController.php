<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Post;
use App\Models\Gallery;
use App\Models\Setting;
use App\Models\Resident;
use App\Models\OrganizationMember;
use Carbon\Carbon;
use Illuminate\Http\Request;

class ApiPublicController extends Controller
{
    /**
     * Data Beranda (Home)
     */
    public function home()
    {
        $posts = Post::where('status', 'published')
            ->orderBy('created_at', 'desc')
            ->take(5)
            ->get()
            ->map(function ($post) {
                // Ensure absolute URL for image if path is relative
                if ($post->image && !str_starts_with($post->image, 'http')) {
                    $post->image = url(ltrim($post->image, '/'));
                }
                return $post;
            });

        $totalPenduduk = Resident::count();
        $totalKK = 12; // Seeding sample
        $totalUMKM = Resident::where('is_umkm', true)->count();
        
        $sejarahSingkat = Setting::get('sejarah');
        $sejarahSingkat = $sejarahSingkat ? \Illuminate\Support\Str::words($sejarahSingkat, 30) : '';
        
        $kades = OrganizationMember::where('level', 1)->first();
        if ($kades && $kades->photo && !str_starts_with($kades->photo, 'http')) {
            $kades->photo = url(ltrim($kades->photo, '/'));
        }

        return response()->json([
            'success' => true,
            'data' => [
                'latest_posts' => $posts,
                'stats' => [
                    'total_penduduk' => $totalPenduduk,
                    'total_kk' => $totalKK,
                    'total_umkm' => $totalUMKM,
                ],
                'sejarah_singkat' => $sejarahSingkat,
                'kades' => $kades
            ]
        ]);
    }

    /**
     * Daftar Berita (dengan pagination & search)
     */
    public function berita(Request $request)
    {
        $query = Post::where('status', 'published')->orderBy('created_at', 'desc');
        
        if ($request->has('search') && !empty($request->search)) {
            $searchTerm = '%' . $request->search . '%';
            $query->where(function($q) use ($searchTerm) {
                $q->where('title', 'like', $searchTerm)
                  ->orWhere('content', 'like', $searchTerm);
            });
        }

        $posts = $query->paginate(10);

        // Map image URLs
        $posts->getCollection()->transform(function ($post) {
            if ($post->image && !str_starts_with($post->image, 'http')) {
                $post->image = url(ltrim($post->image, '/'));
            }
            return $post;
        });

        return response()->json([
            'success' => true,
            'data' => $posts
        ]);
    }

    /**
     * Detail Berita
     */
    public function detailBerita($slug)
    {
        $post = Post::where('slug', $slug)->where('status', 'published')->first();

        if (!$post) {
            return response()->json([
                'success' => false,
                'message' => 'Berita tidak ditemukan.'
            ], 404);
        }

        if ($post->image && !str_starts_with($post->image, 'http')) {
            $post->image = url(ltrim($post->image, '/'));
        }

        return response()->json([
            'success' => true,
            'data' => $post
        ]);
    }

    /**
     * Galeri Foto Desa
     */
    public function galeri()
    {
        $galleries = Gallery::orderBy('created_at', 'desc')->get()->map(function ($gallery) {
            if ($gallery->image && !str_starts_with($gallery->image, 'http')) {
                $gallery->image = url(ltrim($gallery->image, '/'));
            }
            return $gallery;
        });

        return response()->json([
            'success' => true,
            'data' => $galleries
        ]);
    }

    /**
     * Profil Lengkap Desa
     */
    public function profil()
    {
        $kades = OrganizationMember::where('level', 1)->first();
        if ($kades && $kades->photo && !str_starts_with($kades->photo, 'http')) {
            $kades->photo = url(ltrim($kades->photo, '/'));
        }

        return response()->json([
            'success' => true,
            'data' => [
                'sejarah' => Setting::get('sejarah'),
                'sambutan' => Setting::get('sambutan') ?: Setting::get('sambutan_kepala'),
                'nama_kepala' => Setting::get('nama_kepala'),
                'visi' => Setting::get('visi'),
                'misi' => Setting::get('misi'),
                'alamat' => Setting::get('alamat'),
                'kontak_telepon' => Setting::get('kontak_telepon'),
                'kontak_email' => Setting::get('kontak_email'),
                'jam_pelayanan' => Setting::get('jam_pelayanan'),
                'peta_lokasi' => Setting::get('peta_lokasi'),
                'kades' => $kades
            ]
        ]);
    }

    /**
     * Struktur Organisasi
     */
    public function struktur()
    {
        $members = OrganizationMember::orderBy('sort_order', 'asc')->get()->map(function ($member) {
            if ($member->photo && !str_starts_with($member->photo, 'http')) {
                $member->photo = url(ltrim($member->photo, '/'));
            }
            return $member;
        });

        return response()->json([
            'success' => true,
            'data' => $members
        ]);
    }

    /**
     * Statistik Kependudukan Desa
     */
    public function statistik()
    {
        $totalPenduduk = Resident::count();
        
        // 1. Gender
        $genderRaw = Resident::selectRaw('jenis_kelamin, count(*) as total')
            ->groupBy('jenis_kelamin')
            ->pluck('total', 'jenis_kelamin')
            ->toArray();
        $genderData = [
            'Laki-laki' => $genderRaw['L'] ?? 0,
            'Perempuan' => $genderRaw['P'] ?? 0
        ];

        // 2. Age Groups
        $residents = Resident::all();
        $ageGroups = [
            'Anak-Anak (0-14)' => 0,
            'Remaja (15-24)' => 0,
            'Dewasa Muda (25-44)' => 0,
            'Dewasa (45-59)' => 0,
            'Lansia (60+)' => 0,
        ];
        foreach ($residents as $r) {
            $age = Carbon::parse($r->tanggal_lahir)->age;
            if ($age <= 14) $ageGroups['Anak-Anak (0-14)']++;
            elseif ($age <= 24) $ageGroups['Remaja (15-24)']++;
            elseif ($age <= 44) $ageGroups['Dewasa Muda (25-44)']++;
            elseif ($age <= 59) $ageGroups['Dewasa (45-59)']++;
            else $ageGroups['Lansia (60+)']++;
        }

        // 3. Religion
        $religionData = Resident::selectRaw('agama, count(*) as total')
            ->groupBy('agama')
            ->pluck('total', 'agama')
            ->toArray();

        // 4. Occupation
        $occupationData = Resident::selectRaw('pekerjaan, count(*) as total')
            ->groupBy('pekerjaan')
            ->orderBy('total', 'desc')
            ->pluck('total', 'pekerjaan')
            ->toArray();

        // 5. Education
        $educationData = Resident::selectRaw('pendidikan, count(*) as total')
            ->groupBy('pendidikan')
            ->pluck('total', 'pendidikan')
            ->toArray();

        // 6. Bansos
        $bansosData = Resident::selectRaw('bantuan_sosial, count(*) as total')
            ->groupBy('bantuan_sosial')
            ->pluck('total', 'bantuan_sosial')
            ->toArray();

        // 7. UMKM
        $umkmData = [
            'Bukan UMKM' => Resident::where('is_umkm', false)->count(),
            'Pelaku UMKM' => Resident::where('is_umkm', true)->count(),
        ];

        return response()->json([
            'success' => true,
            'data' => [
                'total_penduduk' => $totalPenduduk,
                'gender' => $genderData,
                'age_groups' => $ageGroups,
                'religion' => $religionData,
                'occupation' => $occupationData,
                'education' => $educationData,
                'bansos' => $bansosData,
                'umkm' => $umkmData
            ]
        ]);
    }
}
