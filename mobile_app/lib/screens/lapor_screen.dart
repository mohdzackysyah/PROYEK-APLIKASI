import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';
import '../services/api_service.dart';
import '../config.dart';

class LaporScreen extends StatefulWidget {
  const LaporScreen({super.key});

  @override
  State<LaporScreen> createState() => _LaporScreenState();
}

class _LaporScreenState extends State<LaporScreen> {
  int _activeSubTab = 0; // 0: Buat Laporan, 1: Daftar Laporan

  // Auth state
  bool _isLoggedIn = false;

  // Form state
  final _judulController = TextEditingController();
  final _deskripsiController = TextEditingController();
  XFile? _selectedPhoto;
  Position? _currentPosition;

  // Loading states
  bool _loadingLocation = false;
  bool _submitting = false;
  bool _historyLoading = false;

  // History list
  List<dynamic> _reports = [];

  final _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _checkLoginStatus();
  }

  @override
  void dispose() {
    _judulController.dispose();
    _deskripsiController.dispose();
    super.dispose();
  }

  Future<void> _checkLoginStatus() async {
    final token = await ApiService.getToken();
    setState(() {
      if (token != null) {
        _isLoggedIn = true;
      } else {
        _isLoggedIn = false;
      }
    });

    if (_isLoggedIn) {
      if (_activeSubTab == 1) {
        _fetchReportsHistory();
      } else {
        _determinePosition();
      }
    }
  }

  Future<void> _fetchReportsHistory() async {
    setState(() {
      _historyLoading = true;
    });
    final result = await ApiService.getReports();
    setState(() {
      _historyLoading = false;
      if (result['success'] == true) {
        _reports = result['data'] as List<dynamic>;
      }
    });
  }

  Future<void> _determinePosition() async {
    setState(() {
      _loadingLocation = true;
    });

    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _showAlert('GPS Tidak Aktif', 'Silakan aktifkan layanan lokasi GPS Anda.');
        setState(() {
          _loadingLocation = false;
        });
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          _showAlert('Izin Ditolak', 'Aplikasi memerlukan izin GPS untuk memetakan lokasi laporan.');
          setState(() {
            _loadingLocation = false;
          });
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        _showAlert('Izin Ditolak Permanen', 'Izinkan akses lokasi melalui pengaturan aplikasi di HP Anda.');
        setState(() {
          _loadingLocation = false;
        });
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.medium,
      );
      
      setState(() {
        _currentPosition = position;
      });
    } catch (e) {
      consoleLog('GPS Error: $e');
    } finally {
      setState(() {
        _loadingLocation = false;
      });
    }
  }

  void consoleLog(String msg) {
    // Print placeholder for debugging if needed
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        imageQuality: 60, // Kompres foto pengaduan
      );
      if (picked != null) {
        setState(() {
          _selectedPhoto = picked;
        });
      }
    } catch (e) {
      _showAlert('Error', 'Gagal memuat kamera/galeri: $e');
    }
  }

  Future<void> _handleSubmit() async {
    final judul = _judulController.text.trim();
    final deskripsi = _deskripsiController.text.trim();

    if (judul.isEmpty || deskripsi.isEmpty) {
      _showAlert('Peringatan', 'Judul dan Deskripsi laporan wajib diisi.');
      return;
    }

    setState(() {
      _submitting = true;
    });

    final result = await ApiService.submitReport(
      judul: judul,
      deskripsi: deskripsi,
      filePath: _selectedPhoto?.path,
      latitude: _currentPosition?.latitude,
      longitude: _currentPosition?.longitude,
    );

    setState(() {
      _submitting = false;
    });

    if (result['success'] == true) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Sukses'),
          content: const Text('Laporan pengaduan berhasil dikirim ke perangkat desa untuk ditindaklanjuti.'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                setState(() {
                  _judulController.clear();
                  _deskripsiController.clear();
                  _selectedPhoto = null;
                  if (_isLoggedIn) {
                    _activeSubTab = 1;
                  }
                });
                if (_isLoggedIn) {
                  _fetchReportsHistory();
                }
              },
              child: const Text('OK'),
            )
          ],
        ),
      );
    } else {
      _showAlert('Gagal Mengirim', result['message'] ?? 'Terjadi kesalahan.');
    }
  }

  void _showAlert(String title, String content) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return FutureBuilder<String?>(
      future: ApiService.getToken(),
      builder: (context, snapshot) {
        final hasToken = snapshot.data != null;
        
        if (hasToken != _isLoggedIn) {
          _isLoggedIn = hasToken;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (_isLoggedIn) {
              if (_activeSubTab == 1) {
                _fetchReportsHistory();
              } else {
                _determinePosition();
              }
            } else {
              setState(() {
                _activeSubTab = 0;
              });
              _determinePosition();
            }
          });
        }

        return Scaffold(
          appBar: AppBar(
            title: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.network(
                  '${Config.baseUrl}/images/logo-bengkalis.png',
                  height: 28,
                  errorBuilder: (context, error, stackTrace) => const Icon(Icons.spa, color: AppColors.primary, size: 22),
                ),
                const SizedBox(width: 10),
                Text(
                  'DESA PENEBAL',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    letterSpacing: 1.0,
                    color: isDark ? Colors.white : AppColors.secondary,
                  ),
                ),
              ],
            ),
            centerTitle: true,
            elevation: 0,
            backgroundColor: isDark ? const Color(0xFF121212) : const Color(0xFFF8FAFC),
            foregroundColor: isDark ? Colors.white : AppColors.secondary,
          ),
          backgroundColor: isDark ? const Color(0xFF121212) : const Color(0xFFF8FAFC),
          body: Column(
            children: [
              // Navigation tabs (Hanya tampil jika sudah login)
              if (_isLoggedIn)
                Container(
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                    border: Border(
                      bottom: BorderSide(
                        color: isDark ? const Color(0xFF2D2D2D) : const Color(0xFFE2E8F0),
                        width: 1,
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      _buildSubTabItem(0, 'Buat Laporan'),
                      _buildSubTabItem(1, 'Laporan Saya'),
                    ],
                  ),
                ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16.0),
                  child: _buildSubTabContent(),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSubTabItem(int index, String label) {
    final active = _activeSubTab == index;
    final color = active ? AppColors.primary : Colors.grey;
    return Expanded(
      child: InkWell(
        onTap: () {
          setState(() {
            _activeSubTab = index;
            if (index == 1) {
              _fetchReportsHistory();
            } else {
              _determinePosition();
            }
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14.0),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: active ? AppColors.primary : Colors.transparent,
                width: 3,
              ),
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: active ? FontWeight.bold : FontWeight.normal,
              color: color,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSubTabContent() {
    if (!_isLoggedIn || _activeSubTab == 0) {
      return _buildFormLapor();
    } else {
      return _buildRiwayatLaporan();
    }
  }

  Widget _buildFormLapor() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildTextField(controller: _judulController, label: 'Topik / Judul Pengaduan', placeholder: 'Contoh: Jalan berlubang di Dusun Krajan'),
        _buildTextField(controller: _deskripsiController, label: 'Deskripsi Laporan Kejadian', maxLines: 4, placeholder: 'Jelaskan kondisi dan detail lokasi kejadian secara lengkap...'),
        
        const SizedBox(height: 6),
        const Text('Unggah Foto Kejadian (Opsional)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _pickImage(ImageSource.camera),
                icon: const Icon(Icons.camera_alt),
                label: const Text('Kamera'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _pickImage(ImageSource.gallery),
                icon: const Icon(Icons.photo_library),
                label: const Text('Galeri'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                ),
              ),
            ),
          ],
        ),

        if (_selectedPhoto != null) ...[
          const SizedBox(height: 12),
          Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.file(
                  File(_selectedPhoto!.path),
                  width: 150,
                  height: 100,
                  fit: BoxFit.cover,
                ),
              ),
              Positioned(
                top: -8,
                right: -8,
                child: IconButton(
                  icon: const Icon(Icons.cancel, color: Colors.red),
                  onPressed: () {
                    setState(() {
                      _selectedPhoto = null;
                    });
                  },
                ),
              )
            ],
          ),
        ],

        const SizedBox(height: 16),
        const Text('Geotagging Lokasi GPS', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark ? const Color(0xFF2D2D2D) : const Color(0xFFE2E8F0),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(isDark ? 0.2 : 0.02),
                blurRadius: 8,
                offset: const Offset(0, 4),
              )
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Icon(
                        _currentPosition != null ? Icons.location_on : Icons.location_off,
                        color: _currentPosition != null ? Colors.green : Colors.red,
                        size: 24,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _currentPosition != null ? 'GPS Aktif' : 'GPS Tidak Aktif',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: _currentPosition != null ? Colors.green : Colors.red,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _loadingLocation
                                  ? 'Mendeteksi lokasi...'
                                  : _currentPosition != null
                                      ? 'Lat: ${_currentPosition!.latitude.toStringAsFixed(6)}, Lng: ${_currentPosition!.longitude.toStringAsFixed(6)}'
                                      : 'Gagal mendeteksi koordinat GPS.',
                              style: const TextStyle(fontSize: 11, color: Colors.grey),
                            )
                          ],
                        ),
                      )
                    ],
                  ),
                ),
                IconButton(
                  onPressed: _loadingLocation ? null : _determinePosition,
                  icon: const Icon(Icons.refresh, size: 20),
                  color: AppColors.primary,
                )
              ],
            ),
          ),
        ),

        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            onPressed: _submitting ? null : _handleSubmit,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: _submitting
                ? const CircularProgressIndicator(color: Colors.white)
                : const Text('Kirim Pengaduan', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ),
      ],
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    int maxLines = 1,
    required String placeholder,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Padding(
      padding: const EdgeInsets.only(bottom: 14.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          const SizedBox(height: 6),
          TextField(
            controller: controller,
            maxLines: maxLines,
            style: TextStyle(color: isDark ? Colors.white : Colors.black87),
            decoration: InputDecoration(
              filled: true,
              fillColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              hintText: placeholder,
              hintStyle: const TextStyle(color: Colors.grey, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRiwayatLaporan() {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_historyLoading) {
      return const Center(child: Padding(
        padding: EdgeInsets.all(24.0),
        child: CircularProgressIndicator(),
      ));
    }

    if (_reports.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 40.0),
        child: Center(
          child: Column(
            children: [
              Icon(Icons.chat_bubble_outline, size: 64, color: Colors.grey),
              SizedBox(height: 16),
              Text(
                'Belum Ada Pengaduan',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              SizedBox(height: 8),
              Text(
                'Semua pengaduan yang Anda kirimkan akan tampil di halaman ini.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey, fontSize: 13),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _reports.length,
      itemBuilder: (context, index) {
        final item = _reports[index];
        final title = item['judul'] ?? '';
        final desc = item['deskripsi'] ?? '';
        final status = item['status'] ?? 'Menunggu';
        final createdAt = item['created_at'] ?? '';
        final photo = item['foto'];
        final reply = item['tanggapan'];

        String formattedDate = '';
        try {
          final dt = DateTime.parse(createdAt);
          formattedDate = '${dt.day}/${dt.month}/${dt.year}';
        } catch (_) {}

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark ? const Color(0xFF2D2D2D) : const Color(0xFFE2E8F0),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(isDark ? 0.2 : 0.02),
                blurRadius: 8,
                offset: const Offset(0, 4),
              )
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(14.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                    ),
                    _buildStatusBadge(status),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Tanggal: $formattedDate',
                  style: const TextStyle(fontSize: 10, color: Colors.grey),
                ),
                const SizedBox(height: 10),
                Text(
                  desc,
                  style: const TextStyle(fontSize: 13, height: 1.4),
                ),

                if (photo != null) ...[
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      photo,
                      width: double.infinity,
                      height: 150,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Container(
                        width: double.infinity,
                        height: 150,
                        color: isDark ? const Color(0xFF262626) : Colors.grey.shade100,
                        child: const Icon(Icons.broken_image, color: Colors.grey),
                      ),
                    ),
                  )
                ],

                if (reply != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF2D2D2D) : const Color(0xFFF1F5F9),
                      border: const Border(left: BorderSide(color: AppColors.primary, width: 3)),
                      borderRadius: const BorderRadius.only(
                        topRight: Radius.circular(8),
                        bottomRight: Radius.circular(8),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Tanggapan Perangkat Desa:',
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.primary),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          reply,
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark ? Colors.white70 : Colors.black87,
                            height: 1.4,
                          ),
                        )
                      ],
                    ),
                  )
                ]
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatusBadge(String status) {
    Color bg = Colors.grey.shade200;
    Color fg = Colors.grey.shade700;
    if (status == 'Selesai') {
      bg = Colors.green.shade50;
      fg = Colors.green.shade700;
    } else if (status == 'Diproses') {
      bg = AppColors.primaryLight;
      fg = AppColors.primary;
    } else if (status == 'Ditolak') {
      bg = Colors.red.shade50;
      fg = Colors.red.shade700;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        status,
        style: TextStyle(color: fg, fontWeight: FontWeight.bold, fontSize: 10),
      ),
    );
  }
}
