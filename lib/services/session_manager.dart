import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persists authentication tokens, cached dealer profile, and cross-tab refresh events.
class SessionManager {
  SessionManager._();

  static final SessionManager instance = SessionManager._();

  static const String _tokenKey = 'jwelx_auth_token';
  static const String _userKey = 'jwelx_user_profile';
  static const String _lastEmailKey = 'jwelx_last_email';
  static const String _biometricKeyKey = 'jwelx_biometric_device_key';

  String? _token;
  Map<String, dynamic>? _user;
  String? _lastEmail;
  String? _biometricDeviceKey;
  bool _initialized = false;

  final ValueNotifier<Map<String, dynamic>?> userNotifier =
      ValueNotifier<Map<String, dynamic>?>(null);

  final ValueNotifier<int> vaultRefreshNotifier = ValueNotifier<int>(0);

  String? get token => _token;
  Map<String, dynamic>? get user => _user;
  String? get lastEmail => _lastEmail;
  String? get biometricDeviceKey => _biometricDeviceKey;
  bool get isLoggedIn => _token != null && _token!.isNotEmpty;

  String get fullName => (_user?['fullName'] as String?) ?? 'Dealer';
  String get businessName =>
      (_user?['businessName'] as String?) ?? 'CaratLens Vault';
  String get email => (_user?['email'] as String?) ?? (_lastEmail ?? '');
  String get vaultCode => (_user?['vaultCode'] as String?) ?? 'CL-0000';
  String get initials => (_user?['initials'] as String?) ?? 'CL';

  String get headerSubtitle => '${businessName.toUpperCase()} · $vaultCode';

  Future<void> init() async {
    if (_initialized) return;
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString(_tokenKey);
    _lastEmail = prefs.getString(_lastEmailKey);
    _biometricDeviceKey = prefs.getString(_biometricKeyKey);
    if (_biometricDeviceKey == null || _biometricDeviceKey!.isEmpty) {
      final rand = Random.secure();
      final bytes = List<int>.generate(16, (_) => rand.nextInt(256));
      _biometricDeviceKey =
          bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
      await prefs.setString(_biometricKeyKey, _biometricDeviceKey!);
    }

    final rawUser = prefs.getString(_userKey);
    if (rawUser != null && rawUser.isNotEmpty) {
      try {
        _user = Map<String, dynamic>.from(jsonDecode(rawUser) as Map);
        userNotifier.value = _user;
      } catch (_) {
        _user = null;
      }
    }
    _initialized = true;
  }

  Future<void> saveSession({
    required String token,
    required Map<String, dynamic> user,
  }) async {
    _token = token;
    _user = Map<String, dynamic>.from(user);
    final emailValue = user['email'] as String?;
    if (emailValue != null && emailValue.isNotEmpty) {
      _lastEmail = emailValue;
    }

    userNotifier.value = _user;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
    await prefs.setString(_userKey, jsonEncode(_user));
    if (_lastEmail != null) {
      await prefs.setString(_lastEmailKey, _lastEmail!);
    }
  }

  Future<void> updateUser(Map<String, dynamic> user) async {
    _user = Map<String, dynamic>.from(user);
    final emailValue = user['email'] as String?;
    if (emailValue != null && emailValue.isNotEmpty) {
      _lastEmail = emailValue;
    }
    userNotifier.value = _user;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userKey, jsonEncode(_user));
    if (_lastEmail != null) {
      await prefs.setString(_lastEmailKey, _lastEmail!);
    }
  }

  Future<void> clearSession() async {
    _token = null;
    _user = null;
    userNotifier.value = null;

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_userKey);
  }

  void notifyVaultChanged() {
    vaultRefreshNotifier.value++;
  }
}
