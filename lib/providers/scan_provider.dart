import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_jewelix_/services/api_service.dart';

class ScanProvider extends ChangeNotifier {
  final ApiService _api = ApiService.instance;

  bool _isProcessing = false;
  bool _isSaving = false;
  String? _errorMessage;
  Map<String, dynamic>? _activeScan;

  bool get isProcessing => _isProcessing;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;
  Map<String, dynamic>? get activeScan => _activeScan;

  Future<Map<String, dynamic>> uploadAndAnalyzeScan({
    required String imagePath,
    String captureMode = 'Full Piece',
    double zoomLevel = 2.0,
    bool enhanced = false,
    int rotation = 0,
    http.Client? client,
  }) async {
    _isProcessing = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _api.uploadAndAnalyzeScan(
        imagePath: imagePath,
        captureMode: captureMode,
        zoomLevel: zoomLevel,
        enhanced: enhanced,
        rotation: rotation,
        client: client,
      );
      _activeScan = response['scan'] as Map<String, dynamic>?;
      return response;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      rethrow;
    } catch (e) {
      _errorMessage = 'Analysis failed: $e';
      rethrow;
    } finally {
      _isProcessing = false;
      notifyListeners();
    }
  }

  Future<void> cancelScan(String scanId) async {
    try {
      await _api.cancelScan(scanId);
    } catch (_) {
      // Ignore cancel failure when closing the screen.
    } finally {
      _activeScan = null;
      _isProcessing = false;
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>> saveScanToVault(
    String scanId, {
    String? stockItemId,
    int restockQuantity = 1,
    Map<String, dynamic>? overrides,
  }) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      return await _api.saveScanToVault(
        scanId,
        stockItemId: stockItemId,
        restockQuantity: restockQuantity,
        overrides: overrides,
      );
    } on ApiException catch (e) {
      _errorMessage = e.message;
      rethrow;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>> saveJewelleryDirect(
    Map<String, dynamic> payload,
  ) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      return await _api.createJewellery(payload);
    } on ApiException catch (e) {
      _errorMessage = e.message;
      rethrow;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }
}
