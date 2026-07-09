import 'dart:typed_data';

Future<void> saveImageWeb(Uint8List bytes, String filename) async {
  // No-op on mobile platforms. Native MethodChannel handles it there.
}
