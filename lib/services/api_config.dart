import 'package:flutter/foundation.dart';

/// Central API base URL configuration for the Jwelx / CaratLens backend.
///
/// Override at build/run time for physical devices with:
/// `flutter run --dart-define=API_BASE_URL=http://<YOUR_PC_LAN_IP>:5000`
class ApiConfig {
  ApiConfig._();

  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');

  static String get baseUrl {
    if (_envBaseUrl.isNotEmpty) {
      return _envBaseUrl.endsWith('/')
          ? _envBaseUrl.substring(0, _envBaseUrl.length - 1)
          : _envBaseUrl;
    }

    if (kIsWeb) {
      return 'http://localhost:5000';
    }

    if (defaultTargetPlatform == TargetPlatform.android) {
      // Android emulator routes 10.0.2.2 to the host machine's localhost.
      return 'http://10.0.2.2:5000';
    }

    return 'http://127.0.0.1:5000';
  }

  static String get apiBaseUrl => '$baseUrl/api';

  /// Converts a backend relative path (e.g. `/uploads/piece.jpg`) into a full URL.
  static String resolveImageUrl(String? path) {
    if (path == null || path.isEmpty) return '';
    if (path.startsWith('http://') || path.startsWith('https://')) {
      return path;
    }
    if (path.startsWith('/uploads/')) {
      return '$baseUrl$path';
    }
    return path;
  }
}
