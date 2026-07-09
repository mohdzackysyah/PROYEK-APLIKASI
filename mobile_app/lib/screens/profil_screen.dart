import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../config.dart';

class ProfilScreen extends StatefulWidget {
  const ProfilScreen({super.key});

  @override
  State<ProfilScreen> createState() => _ProfilScreenState();
}

class _ProfilScreenState extends State<ProfilScreen> {
  bool _isLoggedIn = false;
  Map<String, dynamic>? _profile;
  bool _loading = true;

  // Toggle mode: 'login' atau 'register'
  String _authMode = 'login';

  // Form Login
  final _loginNikController = TextEditingController();
  final _loginPasswordController = TextEditingController();
  bool _loginLoading = false;

  // Form Registrasi
  final _regNikController = TextEditingController();
  final _regDobController = TextEditingController();
  final _regPasswordController = TextEditingController();
  final _regPasswordConfController = TextEditingController();
  bool _regLoading = false;

  @override
  void initState() {
    super.initState();
    _checkSession();
  }

  @override
  void dispose() {
    _loginNikController.dispose();
    _loginPasswordController.dispose();
    _regNikController.dispose();
    _regDobController.dispose();
    _regPasswordController.dispose();
    _regPasswordConfController.dispose();
    super.dispose();
  }

  Future<void> _checkSession() async {
    setState(() {
      _loading = true;
    });

    final token = await ApiService.getToken();
    if (token != null) {
      final result = await ApiService.getUserProfileServer();
      if (result['success'] == true) {
        setState(() {
          _isLoggedIn = true;
          _profile = result['resident'] as Map<String, dynamic>;
        });
        await ApiService.saveProfile(_profile!);
      } else {
        // Token expired
        await ApiService.logoutLocal();
        setState(() {
          _isLoggedIn = false;
          _profile = null;
        });
      }
    } else {
      setState(() {
        _isLoggedIn = false;
        _profile = null;
      });
    }

    setState(() {
      _loading = false;
    });
  }

  Future<void> _handleLogin() async {
    final nik = _loginNikController.text.trim();
    final password = _loginPasswordController.text.trim();

    if (nik.isEmpty || password.isEmpty) {
      _showAlert('Peringatan', 'Silakan isi NIK dan Password.');
      return;
    }
    if (nik.length != 16) {
      _showAlert('Peringatan', 'NIK harus terdiri dari 16 digit.');
      return;
    }

    setState(() {
      _loginLoading = true;
    });

    final result = await ApiService.login(nik, password);

    setState(() {
      _loginLoading = false;
    });

    if (result['success'] == true) {
      await ApiService.saveToken(result['token']);
      await ApiService.saveProfile(result['resident']);
      
      setState(() {
        _isLoggedIn = true;
        _profile = result['resident'];
      });

      _loginNikController.clear();
      _loginPasswordController.clear();
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Login berhasil!')),
      );

      _checkSession(); // Refresh data profile lengkap
    } else {
      _showAlert('Gagal Masuk', result['message'] ?? 'NIK atau Password salah.');
    }
  }

  Future<void> _handleRegister() async {
    final nik = _regNikController.text.trim();
    final dob = _regDobController.text.trim();
    final password = _regPasswordController.text.trim();
    final passwordConf = _regPasswordConfController.text.trim();

    if (nik.isEmpty || dob.isEmpty || password.isEmpty || passwordConf.isEmpty) {
      _showAlert('Peringatan', 'Semua kolom wajib diisi.');
      return;
    }
    if (nik.length != 16) {
      _showAlert('Peringatan', 'NIK harus terdiri dari 16 digit.');
      return;
    }
    if (password != passwordConf) {
      _showAlert('Peringatan', 'Konfirmasi password tidak cocok.');
      return;
    }

    setState(() {
      _regLoading = true;
    });

    final result = await ApiService.register(nik, dob, password, passwordConf);

    setState(() {
      _regLoading = false;
    });

    if (result['success'] == true) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Sukses'),
          content: const Text('Akun warga berhasil dibuat. Silakan login menggunakan NIK Anda.'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                setState(() {
                  _authMode = 'login';
                  _loginNikController.text = nik;
                  // Clear register form
                  _regNikController.clear();
                  _regDobController.clear();
                  _regPasswordController.clear();
                  _regPasswordConfController.clear();
                });
              },
              child: const Text('OK'),
            )
          ],
        ),
      );
    } else {
      _showAlert('Pendaftaran Gagal', result['message'] ?? 'NIK tidak terdaftar atau data tidak cocok.');
    }
  }

  Future<void> _handleLogout() async {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Apakah Anda yakin ingin keluar dari akun warga?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              setState(() {
                _loading = true;
              });
              await ApiService.logoutServer();
              setState(() {
                _isLoggedIn = false;
                _profile = null;
                _loading = false;
              });
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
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

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime(2000),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
      builder: (context, child) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              onSurface: isDark ? Colors.white : Colors.black87,
              surface: isDark ? const Color(0xFF1E1E1E) : Colors.white,
            ),
            dialogBackgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      final year = picked.year;
      final month = picked.month.toString().padLeft(2, '0');
      final day = picked.day.toString().padLeft(2, '0');
      setState(() {
        _regDobController.text = '$year-$month-$day';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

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
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: _isLoggedIn && _profile != null
                  ? _buildProfileContent()
                  : _buildAuthContent(),
            ),
    );
  }

  Widget _buildProfileContent() {
    final name = _profile!['nama_lengkap'] ?? '';
    final nik = _profile!['nik'] ?? '';
    final place = _profile!['tempat_lahir'] ?? '';
    final dob = _profile!['tanggal_lahir'] ?? '';
    final rt = _profile!['rt'] ?? '';
    final rw = _profile!['rw'] ?? '';
    final job = _profile!['pekerjaan'] ?? '';
    final religion = _profile!['agama'] ?? '';
    final gender = _profile!['jenis_kelamin'] == 'L' ? 'Laki-laki' : 'Perempuan';
    final edu = _profile!['pendidikan'] ?? '';
    final bansos = _profile!['bantuan_sosial'] ?? 'Tidak Ada';

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      children: [
        // 1. DIGITAL ID CARD
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20.0),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.secondary, AppColors.primary],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withOpacity(0.35),
                blurRadius: 15,
                spreadRadius: 1,
                offset: const Offset(0, 8),
              )
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Card Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Image.network(
                        '${Config.baseUrl}/images/logo-bengkalis.png',
                        height: 24,
                        errorBuilder: (context, error, stackTrace) => const Icon(Icons.spa, color: Colors.white, size: 24),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'PEMERINTAH DESA PENEBAL',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                              letterSpacing: 0.8,
                              shadows: [
                                Shadow(
                                  color: Colors.black.withOpacity(0.3),
                                  offset: const Offset(0, 1),
                                  blurRadius: 2,
                                )
                              ]
                            ),
                          ),
                          const Text(
                            'KARTU IDENTITAS DIGITAL WARGA',
                            style: TextStyle(
                              color: Colors.white70,
                              fontWeight: FontWeight.bold,
                              fontSize: 8,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  // Gold chip simulation
                  Container(
                    width: 30,
                    height: 22,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.amber.shade300, Colors.amber.shade500],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: Colors.amber.shade700, width: 0.5),
                    ),
                  )
                ],
              ),
              const SizedBox(height: 12),
              Container(height: 1, color: Colors.white.withOpacity(0.15)),
              const SizedBox(height: 12),

              // Card Body
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Details
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildCardField('NIK', nik.replaceAllMapped(RegExp(r".{4}"), (match) => "${match.group(0)}   ").trim()),
                        _buildCardField('NAMA', name.toUpperCase()),
                        _buildCardField('TTL', '$place, $dob'),
                        _buildCardField('RT / RW', 'RT $rt / RW $rw'),
                        _buildCardField('PEKERJAAN', job),
                      ],
                    ),
                  ),

                  // QR Code
                  Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 6,
                            )
                          ]
                        ),
                        child: Image.network(
                          'https://api.qrserver.com/v1/create-qr-code/?size=150x150&data=$nik',
                          width: 76,
                          height: 76,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => Container(
                            width: 76,
                            height: 76,
                            color: Colors.white,
                            child: const Icon(Icons.qr_code, color: Colors.black, size: 40),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'SCAN VERIFIKASI',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 7.5,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      )
                    ],
                  )
                ],
              ),
              const SizedBox(height: 12),
              Container(height: 1, color: Colors.white.withOpacity(0.15)),
              const SizedBox(height: 10),

              // Footer Card
              const Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.verified_user, size: 10, color: Colors.white),
                    SizedBox(width: 4),
                    Text(
                      'TERVERIFIKASI SISTEM KEPENDUDUKAN DESA PENEBAL',
                      style: TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold, letterSpacing: 0.3),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        // 2. Extra Profile Fields Menu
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
                const Text('Informasi Tambahan', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 12),
                _buildProfileRow('Agama', religion),
                _buildProfileRow('Jenis Kelamin', gender),
                _buildProfileRow('Pendidikan', edu),
                _buildProfileRow(
                  'Bantuan Sosial',
                  bansos,
                  textColor: bansos != 'Tidak Ada' ? Colors.green.shade600 : null,
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 20),

        // 3. Logout Button
        SizedBox(
          width: double.infinity,
          height: 48,
          child: OutlinedButton.icon(
            onPressed: _handleLogout,
            icon: const Icon(Icons.logout, color: Colors.red),
            label: const Text('Keluar dari Akun Warga', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Colors.red),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCardField(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Colors.white60, fontSize: 8, fontWeight: FontWeight.bold)),
          const SizedBox(height: 1),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileRow(String label, String value, {Color? textColor}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey, fontSize: 13)),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 13,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAuthContent() {
    return Column(
      children: [
        // App Logo Icon
        const SizedBox(height: 16),
        Image.network(
          '${Config.baseUrl}/images/logo-bengkalis.png',
          height: 64,
          errorBuilder: (context, error, stackTrace) => const Icon(Icons.spa_outlined, size: 64, color: AppColors.primary),
        ),
        const SizedBox(height: 10),
        const Text('Desa Penebal Mobile', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        const Text(
          'Dapatkan akses penuh ke kartu digital, riwayat pengajuan surat, dan laporan pengaduan desa.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.grey, fontSize: 12, height: 1.4),
        ),
        const SizedBox(height: 24),

        // Tab Selector Login/Register
        Row(
          children: [
            _buildAuthSelector('login', 'Masuk'),
            _buildAuthSelector('register', 'Aktivasi Akun'),
          ],
        ),
        const SizedBox(height: 24),

        // Auth Form Content
        _authMode == 'login' ? _buildLoginForm() : _buildRegisterForm(),
      ],
    );
  }

  Widget _buildAuthSelector(String mode, String label) {
    final active = _authMode == mode;
    return Expanded(
      child: InkWell(
        onTap: () {
          setState(() {
            _authMode = mode;
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12.0),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: active ? AppColors.primary : Colors.grey.shade300,
                width: active ? 3 : 1,
              ),
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: active ? FontWeight.bold : FontWeight.normal,
              color: active ? AppColors.primary : Colors.grey,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLoginForm() {
    return Column(
      children: [
        _buildTextField(
          controller: _loginNikController,
          label: 'NIK Warga',
          placeholder: 'Masukkan 16 digit NIK Anda',
          keyboardType: TextInputType.number,
          maxLength: 16,
        ),
        _buildTextField(
          controller: _loginPasswordController,
          label: 'Kata Sandi / PIN',
          placeholder: 'Masukkan password akun warga',
          obscureText: true,
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            onPressed: _loginLoading ? null : _handleLogin,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: _loginLoading
                ? const CircularProgressIndicator(color: Colors.white)
                : const Text('Masuk Ke Aplikasi', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ),
      ],
    );
  }

  Widget _buildRegisterForm() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            color: AppColors.primaryLight,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.primary.withOpacity(0.2)),
          ),
          child: Row(
            children: [
              const Icon(Icons.info, color: AppColors.primary),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Aktivasi akun memerlukan data NIK dan Tanggal Lahir Anda yang sudah diinput oleh admin di database kependudukan desa.',
                  style: TextStyle(fontSize: 10.5, color: AppColors.primary, height: 1.4),
                ),
              ),
            ],
          ),
        ),
        _buildTextField(
          controller: _regNikController,
          label: 'NIK Anda',
          placeholder: 'Masukkan 16 digit NIK Anda',
          keyboardType: TextInputType.number,
          maxLength: 16,
        ),
        _buildTextField(
          controller: _regDobController,
          label: 'Tanggal Lahir',
          placeholder: 'Pilih tanggal lahir Anda',
          readOnly: true,
          suffixIcon: const Icon(Icons.calendar_today, size: 18, color: AppColors.primary),
          onTap: () => _selectDate(context),
        ),
        _buildTextField(
          controller: _regPasswordController,
          label: 'Buat Password Baru (Min 6 Karakter)',
          placeholder: 'Buat password aman',
          obscureText: true,
        ),
        _buildTextField(
          controller: _regPasswordConfController,
          label: 'Konfirmasi Password Baru',
          placeholder: 'Ketik ulang password',
          obscureText: true,
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            onPressed: _regLoading ? null : _handleRegister,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: _regLoading
                ? const CircularProgressIndicator(color: Colors.white)
                : const Text('Aktivasi Akun Warga', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ),
      ],
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String placeholder,
    bool obscureText = false,
    TextInputType keyboardType = TextInputType.text,
    int? maxLength,
    VoidCallback? onTap,
    bool readOnly = false,
    Widget? suffixIcon,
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
            obscureText: obscureText,
            keyboardType: keyboardType,
            maxLength: maxLength,
            readOnly: readOnly,
            onTap: onTap,
            style: TextStyle(color: isDark ? Colors.white : Colors.black87),
            decoration: InputDecoration(
              filled: true,
              fillColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              hintText: placeholder,
              hintStyle: const TextStyle(color: Colors.grey, fontSize: 13),
              counterText: '',
              suffixIcon: suffixIcon,
            ),
          ),
        ],
      ),
    );
  }
}
