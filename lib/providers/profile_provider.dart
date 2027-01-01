import 'package:flutter/foundation.dart';
import 'package:flutter_jewelix_/services/api_service.dart';
import 'package:flutter_jewelix_/services/session_manager.dart';

class ProfileProvider extends ChangeNotifier {
  final ApiService _api = ApiService.instance;
  final SessionManager _session = SessionManager.instance;

  bool _isLoading = false;
  bool _isSaving = false;
  String? _errorMessage;
  Map<String, dynamic>? _profile;
  Map<String, dynamic>? _vaultSync;

  ProfileProvider() {
    _profile = _session.user;
  }

  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;
  Map<String, dynamic>? get profile => _profile ?? _session.user;
  Map<String, dynamic>? get vaultSync => _vaultSync;

  String get syncStatusMessage =>
      (_vaultSync?['statusMessage'] as String?) ??
      'Vault session ready for logout';

  Future<Map<String, dynamic>?> fetchProfile() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final data = await _api.getProfile();
      _profile = data['profile'] as Map<String, dynamic>?;
      _vaultSync = data['vaultSync'] as Map<String, dynamic>?;
      return _profile;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      rethrow;
    } catch (_) {
      return _profile;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>> updateProfile({
    required String fullName,
    required String businessName,
    required String email,
    required String phone,
  }) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final data = await _api.updateProfile(
        fullName: fullName,
        businessName: businessName,
        email: email,
        phone: phone,
      );
      if (data['profile'] is Map<String, dynamic>) {
        _profile = data['profile'] as Map<String, dynamic>;
      }
      return data;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      rethrow;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>> changePassword({
    String? currentPassword,
    required String newPassword,
  }) async {
    try {
      final data = await _api.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
      if (data['profile'] is Map<String, dynamic>) {
        _profile = data['profile'] as Map<String, dynamic>;
        notifyListeners();
      }
      return data;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
      rethrow;
    }
  }

  Future<Map<String, dynamic>> toggleBiometric({
    required bool biometricEnabled,
  }) async {
    try {
      final data = await _api.toggleBiometric(
        biometricEnabled: biometricEnabled,
      );
      if (data['profile'] is Map<String, dynamic>) {
        _profile = data['profile'] as Map<String, dynamic>;
        notifyListeners();
      }
      return data;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
      rethrow;
    }
  }
}
