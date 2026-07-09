import 'package:flutter/material.dart';

class Config {
  // If using Android Emulator: http://10.0.2.2:8000
  // If using iOS Simulator: http://localhost:8000
  // If using Physical Device: Use your computer's local IP (e.g. http://192.168.x.x:8000)
  static const String baseUrl = 'http://192.168.1.5:8000';
  static const String apiUrl = '$baseUrl/api';
}

class AppColors {
  static const Color primary = Color(0xFF0B663E);
  static const Color primaryDark = Color(0xFF074E2F);
  static const Color primaryLight = Color(0xFFF0FDF4);
  static const Color accent = Color(0xFF10B981);
  static const Color secondary = Color(0xFF0B2216);
}
