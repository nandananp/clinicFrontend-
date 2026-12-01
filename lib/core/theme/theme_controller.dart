import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ThemeController {
  ThemeController._();

  static const _storage = FlutterSecureStorage();
  static final ValueNotifier<bool> isDark = ValueNotifier(false);

  static Future<void> load() async {
    try {
      final value = await _storage.read(key: 'clinic_dark_mode');
      isDark.value = value == 'true';
    } catch (_) {
      isDark.value = false;
    }
  }

  static Future<void> setDark(bool value) async {
    isDark.value = value;
    try {
      await _storage.write(key: 'clinic_dark_mode', value: value.toString());
    } catch (_) {
      // Keep the current selection for this session if device storage fails.
    }
  }
}
