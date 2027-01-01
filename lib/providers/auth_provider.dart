import 'package:flutter/foundation.dart';
import 'package:flutter_jewelix_/services/api_service.dart';
import 'package:flutter_jewelix_/services/session_manager.dart';

class AuthProvider extends ChangeNotifier {
  final ApiService _api = ApiService.instance;
  final SessionManager _session = SessionManager.instance;

  bool _isLoading = false;
  String? _errorMessage;

  AuthProvider() {
    _session.userNotifier.addListener(_onUserChanged);
  }

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Map<String, dynamic>? get user => _session.user;
  bool get isLoggedIn => _session.isLoggedIn;
  String get fullName => _session.fullName;
  String get businessName => _session.businessName;
  String get email => _session.email;
  String? get lastEmail => _session.lastEmail;
  String get vaultCode => _session.vaultCode;
  String get initials => _session.initials;
  String get headerSubtitle => _session.headerSubtitle;

  void _onUserChanged() {
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  Future<Map<String, dynamic>?> checkSession() async {
    await _session.init();
    if (!_session.isLoggedIn) {
      notifyListeners();
      return null;
    }

    try {
      final data = await _api.getMe();
      notifyListeners();
      return data['user'] as Map<String, dynamic>?;
    } catch (_) {
      await _session.clearSession();
      notifyListeners();
      return null;
    }
  }

  Future<Map<String, dynamic>?> login({
    required String email,
    required String password,
  }) async {
    _setLoading(true);
    try {
      final data = await _api.login(email: email, password: password);
      return data;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      rethrow;
    } catch (e) {
      _errorMessage = 'Login failed: $e';
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<Map<String, dynamic>?> biometricLogin({
    required String email,
  }) async {
    _setLoading(true);
    try {
      final data = await _api.biometricLogin(email: email);
      return data;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      rethrow;
    } catch (e) {
      _errorMessage = 'Biometric sign-in failed: $e';
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<Map<String, dynamic>> register({
    required String fullName,
    required String businessName,
    required String email,
    required String password,
    required bool agreeTerms,
    String phone = '',
  }) async {
    _setLoading(true);
    try {
      return await _api.register(
        fullName: fullName,
        businessName: businessName,
        email: email,
        password: password,
        agreeTerms: agreeTerms,
        phone: phone,
      );
    } on ApiException catch (e) {
      _errorMessage = e.message;
      rethrow;
    } catch (e) {
      _errorMessage = 'Registration failed: $e';
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<Map<String, dynamic>> verifyEmail({
    required String email,
    required String otp,
  }) async {
    _setLoading(true);
    try {
      return await _api.verifyEmail(email: email, otp: otp);
    } on ApiException catch (e) {
      _errorMessage = e.message;
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<Map<String, dynamic>> resendOtp({required String email}) async {
    _setLoading(true);
    try {
      return await _api.resendOtp(email: email);
    } on ApiException catch (e) {
      _errorMessage = e.message;
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<Map<String, dynamic>> changeEmail({
    required String currentEmail,
    required String newEmail,
  }) async {
    _setLoading(true);
    try {
      return await _api.changeEmail(
        currentEmail: currentEmail,
        newEmail: newEmail,
      );
    } on ApiException catch (e) {
      _errorMessage = e.message;
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<Map<String, dynamic>> forgotPassword({required String email}) async {
    _setLoading(true);
    try {
      return await _api.forgotPassword(email: email);
    } on ApiException catch (e) {
      _errorMessage = e.message;
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<Map<String, dynamic>> verifyResetOtp({
    required String email,
    required String otp,
  }) async {
    _setLoading(true);
    try {
      return await _api.verifyResetOtp(email: email, otp: otp);
    } on ApiException catch (e) {
      _errorMessage = e.message;
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<Map<String, dynamic>> resetPassword({
    required String email,
    required String otp,
    required String newPassword,
  }) async {
    _setLoading(true);
    try {
      return await _api.resetPassword(
        email: email,
        otp: otp,
        newPassword: newPassword,
      );
    } on ApiException catch (e) {
      _errorMessage = e.message;
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<Map<String, dynamic>> createSupportTicket({
    required String email,
    required String subject,
    required String message,
  }) {
    return _api.createSupportTicket(
      email: email,
      subject: subject,
      message: message,
    );
  }

  Future<void> logout() async {
    _setLoading(true);
    try {
      await _api.logout();
    } catch (_) {
      // Session is cleared in ApiService even when the server is unreachable.
    } finally {
      _setLoading(false);
    }
  }

  void _setLoading(bool value) {
    _isLoading = value;
    if (value) _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _session.userNotifier.removeListener(_onUserChanged);
    super.dispose();
  }
}
