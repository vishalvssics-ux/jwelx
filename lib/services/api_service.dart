import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'api_config.dart';
import 'session_manager.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

/// Complete REST API client connecting all CaratLens / Jwelx Flutter screens
/// to the `jwelx_backend` Express + MongoDB server.
class ApiService {
  ApiService._();

  static final ApiService instance = ApiService._();

  static const Duration _timeout = Duration(seconds: 20);

  Map<String, String> _headers({bool includeAuth = true, bool isJson = true}) {
    final headers = <String, String>{};
    if (isJson) {
      headers['Content-Type'] = 'application/json';
    }
    headers['Accept'] = 'application/json';

    if (includeAuth) {
      final token = SessionManager.instance.token;
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }
    return headers;
  }

  Uri _uri(String path, [Map<String, String>? queryParams]) {
    final cleanPath = path.startsWith('/') ? path : '/$path';
    final base = Uri.parse('${ApiConfig.apiBaseUrl}$cleanPath');
    if (queryParams == null || queryParams.isEmpty) {
      return base;
    }
    return base.replace(queryParameters: queryParams);
  }

  Future<Map<String, dynamic>> _handleResponse(http.Response response) async {
    Map<String, dynamic> body;
    try {
      final decoded = jsonDecode(response.body);
      body = decoded is Map<String, dynamic>
          ? decoded
          : <String, dynamic>{'data': decoded};
    } catch (_) {
      body = <String, dynamic>{
        'success': response.statusCode >= 200 && response.statusCode < 300,
        'message': response.body.isNotEmpty
            ? response.body
            : 'Unexpected server response (${response.statusCode})',
      };
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return body;
    }

    final message = (body['message'] as String?) ??
        'Request failed with status ${response.statusCode}';
    throw ApiException(message, statusCode: response.statusCode);
  }

  Future<Map<String, dynamic>> _request(
    Future<http.Response> Function() fn,
  ) async {
    try {
      final response = await fn().timeout(_timeout);
      return _handleResponse(response);
    } on ApiException {
      rethrow;
    } on SocketException {
      throw ApiException(
        'Cannot reach Jwelx server at ${ApiConfig.baseUrl}. Make sure node server.js is running.',
      );
    } on TimeoutException {
      throw ApiException('Server request timed out. Please try again.');
    } catch (e) {
      throw ApiException('Network error: $e');
    }
  }

  // ==================== HEALTH ====================

  Future<Map<String, dynamic>> checkHealth() {
    return _request(
      () => http.get(_uri('/health'), headers: _headers(includeAuth: false)),
    );
  }

  // ==================== AUTH ====================

  Future<Map<String, dynamic>> register({
    required String fullName,
    required String businessName,
    required String email,
    required String password,
    required bool agreeTerms,
    String phone = '',
  }) async {
    final data = await _request(
      () => http.post(
        _uri('/auth/register'),
        headers: _headers(includeAuth: false),
        body: jsonEncode({
          'fullName': fullName,
          'businessName': businessName,
          'email': email,
          'password': password,
          'agreeTerms': agreeTerms,
          'phone': phone,
        }),
      ),
    );

    if (data['token'] is String && data['user'] is Map<String, dynamic>) {
      await SessionManager.instance.saveSession(
        token: data['token'] as String,
        user: data['user'] as Map<String, dynamic>,
      );
    }
    return data;
  }

  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final deviceKey = SessionManager.instance.biometricDeviceKey;
    final data = await _request(
      () => http.post(
        _uri('/auth/login'),
        headers: _headers(includeAuth: false),
        body: jsonEncode({
          'email': email,
          'password': password,
          if (deviceKey != null && deviceKey.isNotEmpty)
            'biometricDeviceKey': deviceKey,
        }),
      ),
    );

    if (data['token'] is String && data['user'] is Map<String, dynamic>) {
      await SessionManager.instance.saveSession(
        token: data['token'] as String,
        user: data['user'] as Map<String, dynamic>,
      );
    }
    return data;
  }

  Future<Map<String, dynamic>> biometricLogin({
    required String email,
    String? biometricDeviceKey,
  }) async {
    final resolvedKey =
        biometricDeviceKey ?? SessionManager.instance.biometricDeviceKey;
    final data = await _request(
      () => http.post(
        _uri('/auth/biometric-login'),
        headers: _headers(includeAuth: false),
        body: jsonEncode({
          'email': email,
          if (resolvedKey != null && resolvedKey.isNotEmpty)
            'biometricDeviceKey': resolvedKey,
        }),
      ),
    );

    if (data['token'] is String && data['user'] is Map<String, dynamic>) {
      await SessionManager.instance.saveSession(
        token: data['token'] as String,
        user: data['user'] as Map<String, dynamic>,
      );
    }
    return data;
  }

  Future<Map<String, dynamic>> verifyEmail({
    required String email,
    required String otp,
  }) async {
    final data = await _request(
      () => http.post(
        _uri('/auth/verify-email'),
        headers: _headers(includeAuth: false),
        body: jsonEncode({'email': email, 'otp': otp}),
      ),
    );

    if (data['token'] is String && data['user'] is Map<String, dynamic>) {
      await SessionManager.instance.saveSession(
        token: data['token'] as String,
        user: data['user'] as Map<String, dynamic>,
      );
    }
    return data;
  }

  Future<Map<String, dynamic>> resendOtp({required String email}) {
    return _request(
      () => http.post(
        _uri('/auth/resend-otp'),
        headers: _headers(includeAuth: false),
        body: jsonEncode({'email': email}),
      ),
    );
  }

  Future<Map<String, dynamic>> changeEmail({
    required String currentEmail,
    required String newEmail,
  }) async {
    final data = await _request(
      () => http.put(
        _uri('/auth/change-email'),
        headers: _headers(includeAuth: false),
        body: jsonEncode({
          'currentEmail': currentEmail,
          'newEmail': newEmail,
        }),
      ),
    );

    if (data['user'] is Map<String, dynamic>) {
      await SessionManager.instance.updateUser(
        data['user'] as Map<String, dynamic>,
      );
    }
    return data;
  }

  Future<Map<String, dynamic>> forgotPassword({required String email}) {
    return _request(
      () => http.post(
        _uri('/auth/forgot-password'),
        headers: _headers(includeAuth: false),
        body: jsonEncode({'email': email}),
      ),
    );
  }

  Future<Map<String, dynamic>> verifyResetOtp({
    required String email,
    required String otp,
  }) {
    return _request(
      () => http.post(
        _uri('/auth/verify-reset-otp'),
        headers: _headers(includeAuth: false),
        body: jsonEncode({'email': email, 'otp': otp}),
      ),
    );
  }

  Future<Map<String, dynamic>> resetPassword({
    required String email,
    required String otp,
    required String newPassword,
  }) {
    return _request(
      () => http.post(
        _uri('/auth/reset-password'),
        headers: _headers(includeAuth: false),
        body: jsonEncode({
          'email': email,
          'otp': otp,
          'newPassword': newPassword,
        }),
      ),
    );
  }

  Future<Map<String, dynamic>> getMe() async {
    final data = await _request(
      () => http.get(_uri('/auth/me'), headers: _headers()),
    );
    if (data['user'] is Map<String, dynamic>) {
      await SessionManager.instance.updateUser(
        data['user'] as Map<String, dynamic>,
      );
    }
    return data;
  }

  Future<Map<String, dynamic>> logout() async {
    try {
      final data = await _request(
        () => http.post(_uri('/auth/logout'), headers: _headers()),
      );
      await SessionManager.instance.clearSession();
      return data;
    } catch (_) {
      await SessionManager.instance.clearSession();
      rethrow;
    }
  }

  // ==================== PROFILE ====================

  Future<Map<String, dynamic>> getProfile() async {
    final data = await _request(
      () => http.get(_uri('/profile'), headers: _headers()),
    );
    if (data['profile'] is Map<String, dynamic>) {
      await SessionManager.instance.updateUser(
        data['profile'] as Map<String, dynamic>,
      );
    }
    return data;
  }

  Future<Map<String, dynamic>> updateProfile({
    required String fullName,
    required String businessName,
    required String email,
    required String phone,
  }) async {
    final data = await _request(
      () => http.put(
        _uri('/profile'),
        headers: _headers(),
        body: jsonEncode({
          'fullName': fullName,
          'businessName': businessName,
          'email': email,
          'phone': phone,
        }),
      ),
    );
    if (data['profile'] is Map<String, dynamic>) {
      await SessionManager.instance.updateUser(
        data['profile'] as Map<String, dynamic>,
      );
    }
    SessionManager.instance.notifyVaultChanged();
    return data;
  }

  Future<Map<String, dynamic>> changePassword({
    String? currentPassword,
    required String newPassword,
  }) async {
    final data = await _request(
      () => http.put(
        _uri('/profile/password'),
        headers: _headers(),
        body: jsonEncode({
          if (currentPassword != null && currentPassword.isNotEmpty)
            'currentPassword': currentPassword,
          'newPassword': newPassword,
        }),
      ),
    );
    if (data['profile'] is Map<String, dynamic>) {
      await SessionManager.instance.updateUser(
        data['profile'] as Map<String, dynamic>,
      );
    }
    return data;
  }

  Future<Map<String, dynamic>> toggleBiometric({
    required bool biometricEnabled,
  }) async {
    final deviceKey = SessionManager.instance.biometricDeviceKey;
    final data = await _request(
      () => http.patch(
        _uri('/profile/biometric'),
        headers: _headers(),
        body: jsonEncode({
          'biometricEnabled': biometricEnabled,
          if (biometricEnabled && deviceKey != null && deviceKey.isNotEmpty)
            'biometricDeviceKey': deviceKey,
        }),
      ),
    );
    if (data['profile'] is Map<String, dynamic>) {
      await SessionManager.instance.updateUser(
        data['profile'] as Map<String, dynamic>,
      );
    }
    return data;
  }

  // ==================== DASHBOARD ====================

  Future<Map<String, dynamic>> getDashboard() {
    return _request(
      () => http.get(_uri('/dashboard'), headers: _headers()),
    );
  }

  // ==================== JEWELLERY VAULT ====================

  Future<Map<String, dynamic>> getRecentJewellery({String query = ''}) {
    final params = query.trim().isNotEmpty ? {'q': query.trim()} : null;
    return _request(
      () => http.get(_uri('/jewellery/recent', params), headers: _headers()),
    );
  }

  Future<Map<String, dynamic>> getJewelleryById(String id) {
    return _request(
      () => http.get(_uri('/jewellery/$id'), headers: _headers()),
    );
  }

  Future<Map<String, dynamic>> createJewellery(Map<String, dynamic> payload) async {
    final data = await _request(
      () => http.post(
        _uri('/jewellery'),
        headers: _headers(),
        body: jsonEncode(payload),
      ),
    );
    SessionManager.instance.notifyVaultChanged();
    return data;
  }

  Future<Map<String, dynamic>> updateJewellery(
    String id,
    Map<String, dynamic> payload,
  ) async {
    final data = await _request(
      () => http.put(
        _uri('/jewellery/$id'),
        headers: _headers(),
        body: jsonEncode(payload),
      ),
    );
    SessionManager.instance.notifyVaultChanged();
    return data;
  }

  Future<Map<String, dynamic>> deleteJewellery(String id) async {
    final data = await _request(
      () => http.delete(_uri('/jewellery/$id'), headers: _headers()),
    );
    SessionManager.instance.notifyVaultChanged();
    return data;
  }

  // ==================== LOW STOCK ====================

  Future<Map<String, dynamic>> getLowStock({String filter = 'all'}) {
    return _request(
      () => http.get(
        _uri('/stock/low', {'filter': filter}),
        headers: _headers(),
      ),
    );
  }

  Future<Map<String, dynamic>> createStockItem(Map<String, dynamic> payload) async {
    final data = await _request(
      () => http.post(
        _uri('/stock'),
        headers: _headers(),
        body: jsonEncode(payload),
      ),
    );
    SessionManager.instance.notifyVaultChanged();
    return data;
  }

  Future<Map<String, dynamic>> restockItem(String id, {int quantity = 1}) async {
    final data = await _request(
      () => http.patch(
        _uri('/stock/$id/restock'),
        headers: _headers(),
        body: jsonEncode({'quantity': quantity}),
      ),
    );
    SessionManager.instance.notifyVaultChanged();
    return data;
  }

  Future<Map<String, dynamic>> recordSale(String id, {int quantity = 1}) async {
    final data = await _request(
      () => http.patch(
        _uri('/stock/$id/sell'),
        headers: _headers(),
        body: jsonEncode({'quantity': quantity}),
      ),
    );
    SessionManager.instance.notifyVaultChanged();
    return data;
  }

  Future<Map<String, dynamic>> deleteStockItem(String id) async {
    final data = await _request(
      () => http.delete(_uri('/stock/$id'), headers: _headers()),
    );
    SessionManager.instance.notifyVaultChanged();
    return data;
  }

  // ==================== AI SCANS ====================

  Future<Map<String, dynamic>> uploadAndAnalyzeScan({
    required String imagePath,
    String captureMode = 'Full Piece',
    double zoomLevel = 2.0,
    bool enhanced = false,
    int rotation = 0,
    http.Client? client,
  }) async {
    final isRemote =
        imagePath.startsWith('http://') || imagePath.startsWith('https://');
    final activeClient = client ?? http.Client();
    final shouldCloseClient = client == null;

    try {
      if (isRemote || kIsWeb) {
        final response = await activeClient
            .post(
              _uri('/scans/analyze'),
              headers: _headers(),
              body: jsonEncode({
                'imageUrl': imagePath,
                'captureMode': captureMode,
                'zoomLevel': zoomLevel,
                'enhanced': enhanced,
                'rotation': rotation,
              }),
            )
            .timeout(_timeout);
        return _handleResponse(response);
      }

      final request = http.MultipartRequest('POST', _uri('/scans/upload'));
      request.headers.addAll(_headers(isJson: false));
      request.fields['captureMode'] = captureMode;
      request.fields['zoomLevel'] = zoomLevel.toString();
      request.fields['enhanced'] = enhanced.toString();
      request.fields['rotation'] = rotation.toString();

      final file = File(imagePath);
      if (await file.exists()) {
        request.files.add(await http.MultipartFile.fromPath('image', imagePath));
      } else {
        request.fields['imageUrl'] = imagePath;
      }

      final streamed = await activeClient.send(request).timeout(_timeout);
      final response = await http.Response.fromStream(streamed);
      return _handleResponse(response);
    } on ApiException {
      rethrow;
    } on SocketException {
      throw ApiException(
        'Cannot reach Jwelx server at ${ApiConfig.baseUrl}. Make sure node server.js is running.',
      );
    } on TimeoutException {
      throw ApiException('Scan upload timed out. Please try again.');
    } catch (e) {
      throw ApiException('Failed to upload scan: $e');
    } finally {
      if (shouldCloseClient) {
        activeClient.close();
      }
    }
  }

  Future<Map<String, dynamic>> cancelScan(String scanId) {
    return _request(
      () => http.patch(_uri('/scans/$scanId/cancel'), headers: _headers()),
    );
  }

  Future<Map<String, dynamic>> saveScanToVault(
    String scanId, {
    String? stockItemId,
    int restockQuantity = 1,
    Map<String, dynamic>? overrides,
  }) async {
    final body = <String, dynamic>{
      if (overrides != null) ...overrides,
      if (stockItemId != null) 'stockItemId': stockItemId,
      if (stockItemId != null) 'restockQuantity': restockQuantity,
    };

    final data = await _request(
      () => http.post(
        _uri('/scans/$scanId/save-to-vault'),
        headers: _headers(),
        body: jsonEncode(body),
      ),
    );
    SessionManager.instance.notifyVaultChanged();
    return data;
  }

  // ==================== SUPPORT ====================

  Future<Map<String, dynamic>> createSupportTicket({
    required String email,
    required String message,
    String subject = 'Email Verification Support',
  }) {
    return _request(
      () => http.post(
        _uri('/support'),
        headers: _headers(includeAuth: false),
        body: jsonEncode({
          'email': email,
          'subject': subject,
          'message': message,
        }),
      ),
    );
  }
}
