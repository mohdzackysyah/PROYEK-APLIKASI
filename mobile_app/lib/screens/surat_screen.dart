import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/api_service.dart';
import '../config.dart';
import '../utils/save_image_helper.dart';

class SuratScreen extends StatefulWidget {
  const SuratScreen({super.key});

  @override
  State<SuratScreen> createState() => _SuratScreenState();
}

class _SuratScreenState extends State<SuratScreen> {
  int _activeSubTab = 0; // 0: Pengajuan, 1: Lacak, 2: Riwayat

  // Autentikasi
  bool _isLoggedIn = false;

  // Loading states
  bool _submitLoading = false;
  bool _trackLoading = false;
  bool _historyLoading = false;

  // Data
  List<dynamic> _history = [];
  Map<String, dynamic>? _trackingResult;

  // Form Lacak
  final _trackCodeController = TextEditingController();
  final _trackNikController = TextEditingController();

  // Form Pengajuan Dasar
  String _jenisSurat = 'domisili';
  final _nikController = TextEditingController();
  final _namaController = TextEditingController();
  XFile? _selectedFile;

  // Form data spesifik
  // 1. Domisili
  final _keperluanDomisiliController = TextEditingController();
  final _alamatDomisiliController = TextEditingController();
  
  // 2. SKTM
  final _keperluanSktmController = TextEditingController();
  final _sekolahRsController = TextEditingController();
  final _penghasilanController = TextEditingController();

  // 3. Pindah
  final _alamatTujuanController = TextEditingController();
  final _rtTujuanController = TextEditingController();
  final _rwTujuanController = TextEditingController();
  final _dusunTujuanController = TextEditingController();
  final _desaTujuanController = TextEditingController();
  final _kecamatanTujuanController = TextEditingController();
  final _kabupatenTujuanController = TextEditingController();
  final _provinsiTujuanController = TextEditingController();
  final _alasanPindahController = TextEditingController();

  final _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _checkLoginStatus();
  }

  @override
  void dispose() {
    _trackCodeController.dispose();
    _trackNikController.dispose();
    _nikController.dispose();
    _namaController.dispose();
    _keperluanDomisiliController.dispose();
    _alamatDomisiliController.dispose();
    _keperluanSktmController.dispose();
    _sekolahRsController.dispose();
    _penghasilanController.dispose();
    _alamatTujuanController.dispose();
    _rtTujuanController.dispose();
    _rwTujuanController.dispose();
    _dusunTujuanController.dispose();
    _desaTujuanController.dispose();
    _kecamatanTujuanController.dispose();
    _kabupatenTujuanController.dispose();
    _provinsiTujuanController.dispose();
    _alasanPindahController.dispose();
    super.dispose();
  }

  Future<void> _checkLoginStatus() async {
    final token = await ApiService.getToken();
    final profile = await ApiService.getProfile();
    setState(() {
      if (token != null && profile != null) {
        _isLoggedIn = true;
        _nikController.text = profile['nik'] ?? '';
        _namaController.text = profile['nama_lengkap'] ?? '';
      } else {
        _isLoggedIn = false;
        _nikController.clear();
        _namaController.clear();
      }
    });

    if (_isLoggedIn && _activeSubTab == 2) {
      _fetchHistory();
    }
  }

  Future<void> _fetchHistory() async {
    setState(() {
      _historyLoading = true;
    });
    final result = await ApiService.getLetterHistory();
    setState(() {
      _historyLoading = false;
      if (result['success'] == true) {
        _history = result['data'] as List<dynamic>;
      }
    });
  }

  Future<void> _pickImage() async {
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 70,
      );
      if (picked != null) {
        setState(() {
          _selectedFile = picked;
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memilih file: $e')),
      );
    }
  }

  Future<void> _handleSubmit() async {
    if (_selectedFile == null) {
      _showAlert('Peringatan', 'Silakan lampirkan berkas/foto pendukung.');
      return;
    }

    final nikVal = _nikController.text.trim();
    final namaVal = _namaController.text.trim();

    if (nikVal.length != 16) {
      _showAlert('Peringatan', 'NIK harus terdiri dari 16 digit.');
      return;
    }
    if (namaVal.isEmpty) {
      _showAlert('Peringatan', 'Nama pemohon wajib diisi.');
      return;
    }

    setState(() {
      _submitLoading = true;
    });

    // Siapkan extraData sesuai jenis surat
    final Map<String, String> extraData = {};
    
    if (_jenisSurat == 'domisili') {
      extraData['keperluan'] = _keperluanDomisiliController.text.trim();
      extraData['alamat_domisili'] = _alamatDomisiliController.text.trim();
    } else if (_jenisSurat == 'sktm') {
      extraData['keperluan'] = _keperluanSktmController.text.trim();
      extraData['nama_sekolah_rs'] = _sekolahRsController.text.trim();
      extraData['penghasilan_orang_tua'] = _penghasilanController.text.trim();
    } else if (_jenisSurat == 'pindah') {
      extraData['alamat_tujuan'] = _alamatTujuanController.text.trim();
      extraData['rt_tujuan'] = _rtTujuanController.text.trim();
      extraData['rw_tujuan'] = _rwTujuanController.text.trim();
      extraData['dusun_tujuan'] = _dusunTujuanController.text.trim();
      extraData['desa_tujuan'] = _desaTujuanController.text.trim();
      extraData['kecamatan_tujuan'] = _kecamatanTujuanController.text.trim();
      extraData['kabupaten_tujuan'] = _kabupatenTujuanController.text.trim();
      extraData['provinsi_tujuan'] = _provinsiTujuanController.text.trim();
      extraData['alasan_pindah'] = _alasanPindahController.text.trim();
    }

    final result = await ApiService.submitLetterRequest(
      jenisSurat: _jenisSurat,
      nik: isMember() ? null : nikVal,
      namaLengkap: isMember() ? null : namaVal,
      filePath: _selectedFile!.path,
      extraData: extraData,
    );

    setState(() {
      _submitLoading = false;
    });

    if (result['success'] == true) {
      final code = result['data']['nomor_pengajuan'];
      _showSuccessDialog(code, _jenisSurat, nikVal);
    } else {
      _showAlert('Gagal', result['message'] ?? 'Terjadi kesalahan.');
    }
  }

  Future<void> _handleTrack() async {
    final code = _trackCodeController.text.trim();
    final nik = _trackNikController.text.trim();

    if (code.isEmpty || nik.isEmpty) {
      _showAlert('Peringatan', 'Masukkan Kode Pelacakan dan NIK.');
      return;
    }

    setState(() {
      _trackLoading = true;
      _trackingResult = null;
    });

    final result = await ApiService.trackLetter(code, nik);

    setState(() {
      _trackLoading = false;
      if (result['success'] == true) {
        _trackingResult = result['data'] as Map<String, dynamic>;
      } else {
        _showAlert('Tidak Ditemukan', result['message'] ?? 'Kode pelacakan atau NIK salah.');
      }
    });
  }

  bool isMember() => _isLoggedIn;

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

  Future<void> _downloadFile(int id) async {
    final profile = await ApiService.getProfile();
    final nik = profile != null ? profile['nik'] : _trackNikController.text.trim();
    if (nik == null || nik.isEmpty) {
      _showAlert('Peringatan', 'NIK tidak ditemukan untuk otorisasi download.');
      return;
    }
    final url = Uri.parse('${Config.apiUrl}/layanan/download/$id?nik=$nik');
    try {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } catch (e) {
      _showAlert('Gagal', 'Tidak dapat mengunduh berkas: $e');
    }
  }

  Future<void> _viewFile(int id) async {
    final profile = await ApiService.getProfile();
    final nik = profile != null ? profile['nik'] : _trackNikController.text.trim();
    if (nik == null || nik.isEmpty) {
      _showAlert('Peringatan', 'NIK tidak ditemukan untuk otorisasi lihat.');
      return;
    }
    final url = Uri.parse('${Config.apiUrl}/layanan/view/$id?nik=$nik');
    try {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } catch (e) {
      _showAlert('Gagal', 'Tidak dapat menampilkan dokumen: $e');
    }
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
            _checkLoginStatus(); // Re-runs session check and loads history if tab 2 is active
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
              // Sub Tabs Row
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
                    _buildSubTabItem(0, 'Buat Pengajuan'),
                    _buildSubTabItem(1, 'Lacak Status'),
                    _buildSubTabItem(2, 'Riwayat'),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16.0),
                  child: _buildSubTabContent(),
                ),
              )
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
            if (index == 2) {
              _checkLoginStatus(); // Recheck auth status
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
    if (_activeSubTab == 0) {
      return _buildFormPengajuan();
    } else if (_activeSubTab == 1) {
      return _buildFormLacak();
    } else {
      return _buildRiwayatSaya();
    }
  }

  Widget _buildFormPengajuan() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!isMember())
          Container(
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: Colors.amber.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.amber.shade200),
            ),
            child: Row(
              children: [
                Icon(Icons.info, color: Colors.amber.shade800),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Mode Guest: Isi data manual. Login via menu Profil untuk pengisian otomatis dan riwayat aman.',
                    style: TextStyle(fontSize: 11, color: Colors.brown),
                  ),
                ),
              ],
            ),
          ),
        
        const Text('Jenis Surat Layanan', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Row(
          children: [
            _buildTypeSelector('domisili', 'Domisili'),
            const SizedBox(width: 8),
            _buildTypeSelector('sktm', 'SKTM'),
            const SizedBox(width: 8),
            _buildTypeSelector('pindah', 'Pindah'),
          ],
        ),
        const SizedBox(height: 16),
        
        _buildTextField(
          controller: _nikController,
          label: 'NIK Pemohon (16 Digit)',
          keyboardType: TextInputType.number,
          maxLength: 16,
          enabled: !isMember(),
        ),
        _buildTextField(
          controller: _namaController,
          label: 'Nama Lengkap Pemohon',
          enabled: !isMember(),
        ),

        // Dynamic Sub-Forms
        if (_jenisSurat == 'domisili') ...[
          _buildTextField(controller: _keperluanDomisiliController, label: 'Keperluan Pembuatan'),
          _buildTextField(controller: _alamatDomisiliController, label: 'Alamat Domisili Lengkap', maxLines: 3),
        ] else if (_jenisSurat == 'sktm') ...[
          _buildTextField(controller: _keperluanSktmController, label: 'Keperluan Pembuatan SKTM'),
          _buildTextField(controller: _sekolahRsController, label: 'Nama Sekolah/RS Rujukan'),
          _buildTextField(controller: _penghasilanController, label: 'Penghasilan Orang Tua Bulanan', keyboardType: TextInputType.number),
        ] else if (_jenisSurat == 'pindah') ...[
          _buildTextField(controller: _alasanPindahController, label: 'Alasan Pindah'),
          _buildTextField(controller: _alamatTujuanController, label: 'Alamat Lengkap Tujuan Pindah', maxLines: 3),
          Row(
            children: [
              Expanded(child: _buildTextField(controller: _rtTujuanController, label: 'RT Tujuan', keyboardType: TextInputType.number)),
              const SizedBox(width: 12),
              Expanded(child: _buildTextField(controller: _rwTujuanController, label: 'RW Tujuan', keyboardType: TextInputType.number)),
            ],
          ),
          _buildTextField(controller: _dusunTujuanController, label: 'Dusun Tujuan'),
          _buildTextField(controller: _desaTujuanController, label: 'Desa/Kelurahan Tujuan'),
          _buildTextField(controller: _kecamatanTujuanController, label: 'Kecamatan Tujuan'),
          _buildTextField(controller: _kabupatenTujuanController, label: 'Kabupaten/Kota Tujuan'),
          _buildTextField(controller: _provinsiTujuanController, label: 'Provinsi Tujuan'),
        ],

        const SizedBox(height: 8),
        const Text('Berkas/Foto Pendukung (Foto KTP/KK/Pengantar RT)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
        const SizedBox(height: 8),
        InkWell(
          onTap: _pickImage,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 20),
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.primary, style: BorderStyle.solid),
              borderRadius: BorderRadius.circular(12),
              color: AppColors.primaryLight.withOpacity(0.2),
            ),
            child: Column(
              children: [
                const Icon(Icons.cloud_upload_outlined, color: AppColors.primary, size: 30),
                const SizedBox(height: 8),
                Text(
                  _selectedFile != null ? _selectedFile!.name : 'Pilih Foto Dokumen',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ],
            ),
          ),
        ),
        
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            onPressed: _submitLoading ? null : _handleSubmit,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: _submitLoading
                ? const CircularProgressIndicator(color: Colors.white)
                : const Text('Kirim Pengajuan Surat', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ),
      ],
    );
  }

  Widget _buildTypeSelector(String value, String label) {
    final active = _jenisSurat == value;
    return Expanded(
      child: ChoiceChip(
        label: Text(label),
        selected: active,
        onSelected: (sel) {
          if (sel) {
            setState(() {
              _jenisSurat = value;
            });
          }
        },
        selectedColor: AppColors.primary,
        labelStyle: TextStyle(
          color: active ? Colors.white : Colors.black87,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    int? maxLength,
    bool enabled = true,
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
            keyboardType: keyboardType,
            maxLines: maxLines,
            maxLength: maxLength,
            enabled: enabled,
            style: TextStyle(color: isDark ? Colors.white : Colors.black87),
            decoration: InputDecoration(
              filled: true,
              fillColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              counterText: '',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFormLacak() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Column(
      children: [
        _buildTextField(controller: _trackCodeController, label: 'Kode Pelacakan (Contoh: DSA-2026-XXXXXX)'),
        _buildTextField(controller: _trackNikController, label: 'NIK Pemohon', keyboardType: TextInputType.number),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            onPressed: _trackLoading ? null : _handleTrack,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: _trackLoading
                ? const CircularProgressIndicator(color: Colors.white)
                : const Text('Lacak Status Surat', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ),

        if (_trackingResult != null) ...[
          const SizedBox(height: 24),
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
                  color: Colors.black.withOpacity(isDark ? 0.2 : 0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                )
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Hasil Pelacakan Surat', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  _buildResultRow('Kode Pengajuan', _trackingResult!['nomor_pengajuan']),
                  _buildResultRow('Jenis Surat', (_trackingResult!['jenis_surat'] as String).toUpperCase()),
                  _buildResultRow('Status', _trackingResult!['status_label'], isBadge: true, status: _trackingResult!['status']),
                  _buildResultRow('Tanggal Ajuan', _trackingResult!['tanggal_pengajuan']),
                  
                  if (_trackingResult!['catatan_operator'] != null) ...[
                    const SizedBox(height: 12),
                    _buildNoteBox('Info Petugas:', _trackingResult!['catatan_operator']),
                  ],

                  if (_trackingResult!['status'] == 'ditolak' && _trackingResult!['alasan_penolakan'] != null) ...[
                    const SizedBox(height: 12),
                    _buildNoteBox('Alasan Penolakan:', _trackingResult!['alasan_penolakan'], isRed: true),
                  ],

                  if (_trackingResult!['siap_download'] == true) ...[
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => _viewFile(_trackingResult!['id']),
                            icon: const Icon(Icons.visibility),
                            label: const Text('Lihat PDF'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => _downloadFile(_trackingResult!['id']),
                            icon: const Icon(Icons.download),
                            label: const Text('Unduh PDF'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green.shade600,
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          )
        ]
      ],
    );
  }

  Widget _buildResultRow(String label, String value, {bool isBadge = false, String? status}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey, fontSize: 13)),
          if (isBadge)
            _buildStatusBadge(value, status)
          else
            Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(String label, String? status) {
    Color bg = Colors.grey.shade200;
    Color fg = Colors.grey.shade700;
    if (status == 'selesai') {
      bg = Colors.green.shade50;
      fg = Colors.green.shade700;
    } else if (status == 'diproses') {
      bg = AppColors.primaryLight;
      fg = AppColors.primary;
    } else if (status == 'ditolak') {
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
        label,
        style: TextStyle(color: fg, fontWeight: FontWeight.bold, fontSize: 11),
      ),
    );
  }

  Widget _buildNoteBox(String title, String content, {bool isRed = false}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isRed ? Colors.red.shade50 : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: isRed ? Colors.red.shade100 : Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: isRed ? Colors.red.shade700 : Colors.grey.shade700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            content,
            style: TextStyle(
              fontSize: 12,
              color: isRed ? Colors.red.shade800 : Colors.black87,
            ),
          )
        ],
      ),
    );
  }

  Widget _buildRiwayatSaya() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    if (!isMember()) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 40.0, horizontal: 20),
        child: Center(
          child: Column(
            children: [
              const Icon(Icons.lock_outline, size: 64, color: Colors.grey),
              const SizedBox(height: 16),
              const Text(
                'Fitur Riwayat Terkunci',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 8),
              const Text(
                'Silakan login terlebih dahulu melalui menu Profil untuk melihat dan menyinkronkan seluruh riwayat pengajuan surat Anda.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey, fontSize: 13, height: 1.4),
              ),
            ],
          ),
        ),
      );
    }

    if (_historyLoading) {
      return const Center(child: Padding(
        padding: EdgeInsets.all(24.0),
        child: CircularProgressIndicator(),
      ));
    }

    if (_history.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 40.0),
        child: Center(
          child: Column(
            children: [
              Icon(Icons.folder_open_outlined, size: 64, color: Colors.grey),
              SizedBox(height: 16),
              Text(
                'Belum Ada Pengajuan',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              SizedBox(height: 8),
              Text(
                'Anda belum melakukan pengajuan surat menggunakan akun terdaftar.',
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
      itemCount: _history.length,
      itemBuilder: (context, index) {
        final item = _history[index];
        final code = item['nomor_pengajuan'] ?? '';
        final type = (item['jenis_surat'] as String).toUpperCase();
        final date = item['tanggal_pengajuan'] ?? '';
        final status = item['status'] as String;
        final statusLabel = item['status_label'] as String;
        final note = item['catatan_operator'];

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
                  children: [
                    Text(code, style: const TextStyle(fontWeight: FontWeight.bold)),
                    _buildStatusBadge(statusLabel, status),
                  ],
                ),
                const SizedBox(height: 10),
                Text('Jenis Surat: $type', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                Text('Tanggal Ajuan: $date', style: const TextStyle(fontSize: 11, color: Colors.grey)),
                
                if (note != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Info: $note',
                    style: TextStyle(
                      fontSize: 11,
                      color: isDark ? Colors.white70 : Colors.black87,
                      fontStyle: FontStyle.italic,
                    ),
                  )
                ],

                if (item['siap_download'] == true) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      ElevatedButton.icon(
                        onPressed: () => _viewFile(item['id']),
                        icon: const Icon(Icons.visibility, size: 16),
                        label: const Text('Lihat PDF', style: TextStyle(fontSize: 11)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          minimumSize: const Size(80, 30),
                        ),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton.icon(
                        onPressed: () => _downloadFile(item['id']),
                        icon: const Icon(Icons.download, size: 16),
                        label: const Text('Unduh PDF', style: TextStyle(fontSize: 11)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green.shade600,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          minimumSize: const Size(80, 30),
                        ),
                      ),
                    ],
                  )
                ]
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _saveReceiptAsImage(GlobalKey boundaryKey, String code) async {
    try {
      final boundary = boundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) {
        _showSnackBar('Gagal memproses gambar.');
        return;
      }
      
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) {
        _showSnackBar('Gagal memproses bytes gambar.');
        return;
      }
      
      final pngBytes = byteData.buffer.asUint8List();

      if (kIsWeb) {
        await saveImageWeb(pngBytes, 'bukti_pengajuan_$code.png');
        _showSnackBar('Gambar struk berhasil diunduh!');
      } else {
        const platform = MethodChannel('com.desa.digital.mobile_app/gallery');
        final result = await platform.invokeMethod('saveImageToGallery', {
          'imageBytes': pngBytes,
          'filename': 'bukti_pengajuan_$code.png',
        });
        if (result != null) {
          _showSnackBar('Gambar berhasil disimpan ke Galeri!');
        } else {
          _showSnackBar('Gagal menyimpan gambar.');
        }
      }
    } catch (e) {
      _showSnackBar('Error: $e');
    }
  }

  void _showSuccessDialog(String code, String jenisSurat, String nikVal) {
    final GlobalKey receiptKey = GlobalKey();
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          contentPadding: const EdgeInsets.all(16.0),
          title: const Row(
            children: [
              Icon(Icons.check_circle, color: Colors.green, size: 28),
              SizedBox(width: 8),
              Text('Pengajuan Sukses', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Pengajuan surat Anda berhasil dikirim ke server desa. Berikut adalah kode pelacakan Anda:',
                style: TextStyle(fontSize: 12, height: 1.4),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              
              // The Receipt Card wrapped in RepaintBoundary
              RepaintBoundary(
                key: receiptKey,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16.0),
                  decoration: BoxDecoration(
                    color: Colors.white, // Light paper background for real receipt look
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.grey.shade300, width: 1),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      )
                    ],
                  ),
                  child: Column(
                    children: [
                      // Header
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.spa, color: AppColors.primary, size: 20),
                          const SizedBox(width: 6),
                          const Text(
                            'PEMERINTAH DESA PENEBAL',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                              color: AppColors.secondary,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'BUKTI PENGAJUAN SURAT',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade600,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const Divider(height: 20, thickness: 1),
                      
                      // Code Label
                      const Text(
                        'KODE PELACAKAN',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey,
                          letterSpacing: 1.5,
                        ),
                      ),
                      const SizedBox(height: 6),
                      
                      // Monospace Code Container
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
                        decoration: BoxDecoration(
                          color: Colors.green.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.green.shade200, style: BorderStyle.solid),
                        ),
                        child: Text(
                          code,
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.green.shade900,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      
                      // Details
                      _buildReceiptRow('Jenis Surat', _getFriendlyJenisSurat(jenisSurat)),
                      const SizedBox(height: 6),
                      _buildReceiptRow('Status', 'MENUNGGU'),
                      const SizedBox(height: 6),
                      _buildReceiptRow('Tanggal', _getFormattedToday()),
                      
                      const Divider(height: 20, thickness: 1),
                      Text(
                        '*Simpan gambar atau salin kode ini untuk melacak status surat.',
                        style: TextStyle(fontSize: 8, color: Colors.grey.shade500, fontStyle: FontStyle.italic),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
              
              const SizedBox(height: 16),
              
              // Copy and Save Actions Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  ElevatedButton.icon(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: code));
                      _showSnackBar('Kode pelacakan disalin!');
                    },
                    icon: const Icon(Icons.copy, size: 16),
                    label: const Text('Salin Kode', style: TextStyle(fontSize: 12)),
                    style: ElevatedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      backgroundColor: Colors.green.shade50,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: () => _saveReceiptAsImage(receiptKey, code),
                    icon: const Icon(Icons.download_rounded, size: 16),
                    label: const Text('Simpan Gambar', style: TextStyle(fontSize: 12)),
                    style: ElevatedButton.styleFrom(
                      foregroundColor: Colors.white,
                      backgroundColor: AppColors.primary,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                setState(() {
                  _selectedFile = null;
                  _keperluanDomisiliController.clear();
                  _alamatDomisiliController.clear();
                  _keperluanSktmController.clear();
                  _sekolahRsController.clear();
                  _penghasilanController.clear();
                  _alamatTujuanController.clear();
                  
                  _trackCodeController.text = code;
                  _trackNikController.text = nikVal;
                  _activeSubTab = 1;
                });
                _handleTrack();
              },
              child: const Text('Lacak Sekarang', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                setState(() {
                  _selectedFile = null;
                  _keperluanDomisiliController.clear();
                  _alamatDomisiliController.clear();
                  _keperluanSktmController.clear();
                  _sekolahRsController.clear();
                  _penghasilanController.clear();
                  _alamatTujuanController.clear();
                });
              },
              style: TextButton.styleFrom(foregroundColor: Colors.grey),
              child: const Text('Tutup'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildReceiptRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.w500),
        ),
        Text(
          value,
          style: const TextStyle(fontSize: 10, color: AppColors.secondary, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  String _getFriendlyJenisSurat(String key) {
    switch (key) {
      case 'SP_DOMISILI':
        return 'Surat Keterangan Domisili';
      case 'SP_SKTM':
        return 'Surat Ket. Tidak Mampu';
      case 'SP_PINDAH':
        return 'Surat Keterangan Pindah';
      default:
        return key;
    }
  }

  String _getFormattedToday() {
    final now = DateTime.now();
    return "${now.day.toString().padLeft(2, '0')}-${now.month.toString().padLeft(2, '0')}-${now.year}";
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
    );
  }
}
