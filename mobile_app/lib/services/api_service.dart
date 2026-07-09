import 'dart:convert';
import 'dart:async';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config.dart';

class ApiService {
  static const String _tokenKey = 'user_token';
  static const String _profileKey = 'user_profile';

  // ==========================================
  // LOCAL SESSION MANAGEMENT
  // ==========================================

  static Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
  }

  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  static Future<void> saveProfile(Map<String, dynamic> profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_profileKey, jsonEncode(profile));
  }

  static Future<Map<String, dynamic>?> getProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_profileKey);
    if (jsonStr == null) return null;
    try {
      return jsonDecode(jsonStr) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  static Future<void> logoutLocal() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_profileKey);
  }

  // ==========================================
  // AUTHENTICATION API
  // ==========================================

  static Future<Map<String, dynamic>> login(String nik, String password) async {
    try {
      final response = await http.post(
        Uri.parse('${Config.apiUrl}/login'),
        headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
        body: jsonEncode({'nik': nik, 'password': password}),
      ).timeout(const Duration(seconds: 5));
      return jsonDecode(response.body) as Map<String, dynamic>;
    } catch (e) {
      return {'success': false, 'message': 'Gagal terhubung ke server: $e'};
    }
  }

  static Future<Map<String, dynamic>> register(
      String nik, String dob, String password, String passwordConf) async {
    try {
      final response = await http.post(
        Uri.parse('${Config.apiUrl}/register'),
        headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
        body: jsonEncode({
          'nik': nik,
          'tanggal_lahir': dob,
          'password': password,
          'password_confirmation': passwordConf,
        }),
      ).timeout(const Duration(seconds: 5));
      return jsonDecode(response.body) as Map<String, dynamic>;
    } catch (e) {
      return {'success': false, 'message': 'Gagal terhubung ke server: $e'};
    }
  }

  static Future<Map<String, dynamic>> logoutServer() async {
    final token = await getToken();
    if (token == null) return {'success': true};
    try {
      final response = await http.post(
        Uri.parse('${Config.apiUrl}/logout'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      ).timeout(const Duration(seconds: 5));
      await logoutLocal();
      return jsonDecode(response.body) as Map<String, dynamic>;
    } catch (e) {
      await logoutLocal();
      return {'success': false, 'message': 'Gagal logout di server: $e'};
    }
  }

  static Future<Map<String, dynamic>> getUserProfileServer() async {
    final token = await getToken();
    if (token == null) return {'success': false, 'message': 'Tidak ada token.'};
    try {
      final response = await http.get(
        Uri.parse('${Config.apiUrl}/user/profile'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      ).timeout(const Duration(seconds: 5));
      return jsonDecode(response.body) as Map<String, dynamic>;
    } catch (e) {
      return {'success': false, 'message': 'Koneksi gagal: $e'};
    }
  }

  // ==========================================
  // PUBLIC INFORMATION API
  // ==========================================

  static Future<Map<String, dynamic>> getHomeData() async {
    try {
      final response = await http.get(Uri.parse('${Config.apiUrl}/home')).timeout(const Duration(seconds: 5));
      return jsonDecode(response.body) as Map<String, dynamic>;
    } catch (e) {
      return {'success': false, 'message': 'Koneksi gagal: $e'};
    }
  }

  static Future<Map<String, dynamic>> getNews({String search = ''}) async {
    try {
      final uri = Uri.parse('${Config.apiUrl}/berita').replace(
        queryParameters: search.isNotEmpty ? {'search': search} : {},
      );
      final response = await http.get(uri).timeout(const Duration(seconds: 5));
      return jsonDecode(response.body) as Map<String, dynamic>;
    } catch (e) {
      return {'success': false, 'message': 'Koneksi gagal: $e'};
    }
  }

  // ==========================================
  // LAYANAN SURAT API
  // ==========================================

  static Future<Map<String, dynamic>> trackLetter(String trackingCode, String nik) async {
    try {
      final response = await http.post(
        Uri.parse('${Config.apiUrl}/layanan/lacak'),
        headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
        body: jsonEncode({
          'kode_pelacakan': trackingCode,
          'nik': nik,
        }),
      ).timeout(const Duration(seconds: 5));
      return jsonDecode(response.body) as Map<String, dynamic>;
    } catch (e) {
      return {'success': false, 'message': 'Koneksi gagal: $e'};
    }
  }

  static Future<Map<String, dynamic>> getLetterHistory() async {
    final token = await getToken();
    if (token == null) return {'success': false, 'message': 'Akses ditolak.'};
    try {
      final response = await http.get(
        Uri.parse('${Config.apiUrl}/layanan/history'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      ).timeout(const Duration(seconds: 5));
      return jsonDecode(response.body) as Map<String, dynamic>;
    } catch (e) {
      return {'success': false, 'message': 'Koneksi gagal: $e'};
    }
  }

  static Future<Map<String, dynamic>> submitLetterRequest({
    required String jenisSurat,
    String? nik,
    String? namaLengkap,
    required String filePath,
    required Map<String, String> extraData,
  }) async {
    final token = await getToken();
    final isMember = token != null;
    final endpoint = isMember ? 'store-member' : 'store-guest';
    
    try {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('${Config.apiUrl}/layanan/$endpoint'),
      );

      // Headers
      request.headers['Accept'] = 'application/json';
      if (isMember) {
        request.headers['Authorization'] = 'Bearer $token';
      }

      // Fields
      request.fields['jenis_surat'] = jenisSurat;
      if (!isMember) {
        request.fields['nik'] = nik ?? '';
        request.fields['nama_lengkap'] = namaLengkap ?? '';
      }

      // Add extra form data
      extraData.forEach((key, value) {
        request.fields[key] = value;
      });

      // Add file
      request.files.add(await http.MultipartFile.fromPath('berkas_pendukung', filePath));

      var streamedResponse = await request.send().timeout(const Duration(seconds: 15));
      var response = await http.Response.fromStream(streamedResponse);
      
      return jsonDecode(response.body) as Map<String, dynamic>;
    } catch (e) {
      return {'success': false, 'message': 'Gagal mengirim pengajuan: $e'};
    }
  }

  // ==========================================
  // CITIZEN REPORTS API (LAPORAN)
  // ==========================================

  static Future<Map<String, dynamic>> getReports() async {
    final token = await getToken();
    if (token == null) return {'success': false, 'message': 'Akses ditolak.'};
    try {
      final response = await http.get(
        Uri.parse('${Config.apiUrl}/laporan'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      ).timeout(const Duration(seconds: 5));
      return jsonDecode(response.body) as Map<String, dynamic>;
    } catch (e) {
      return {'success': false, 'message': 'Koneksi gagal: $e'};
    }
  }

  static Future<Map<String, dynamic>> submitReport({
    required String judul,
    required String deskripsi,
    String? filePath,
    double? latitude,
    double? longitude,
  }) async {
    final token = await getToken();
    final isMember = token != null;
    final endpoint = isMember ? 'laporan' : 'laporan-guest';

    try {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('${Config.apiUrl}/$endpoint'),
      );

      request.headers['Accept'] = 'application/json';
      if (isMember) {
        request.headers['Authorization'] = 'Bearer $token';
      }

      request.fields['judul'] = judul;
      request.fields['deskripsi'] = deskripsi;
      
      if (latitude != null) {
        request.fields['latitude'] = latitude.toString();
      }
      if (longitude != null) {
        request.fields['longitude'] = longitude.toString();
      }

      if (filePath != null && filePath.isNotEmpty) {
        request.files.add(await http.MultipartFile.fromPath('foto', filePath));
      }

      var streamedResponse = await request.send().timeout(const Duration(seconds: 15));
      var response = await http.Response.fromStream(streamedResponse);

      return jsonDecode(response.body) as Map<String, dynamic>;
    } catch (e) {
      return {'success': false, 'message': 'Gagal mengirim pengaduan: $e'};
    }
  }
}
