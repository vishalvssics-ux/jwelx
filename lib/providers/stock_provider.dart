import 'package:flutter/foundation.dart';
import 'package:flutter_jewelix_/services/api_service.dart';
import 'package:flutter_jewelix_/services/session_manager.dart';

class StockProvider extends ChangeNotifier {
  final ApiService _api = ApiService.instance;
  final SessionManager _session = SessionManager.instance;

  static const List<String> filterKeys = ['all', 'critical', 'gold18k'];

  int _selectedFilter = 0;
  bool _isLoading = false;
  String? _errorMessage;
  int _totalAlerts = 0;
  int _criticalCount = 0;
  int _gold18kCount = 0;
  List<Map<String, dynamic>> _items = [];

  StockProvider() {
    _session.vaultRefreshNotifier.addListener(_onVaultRefresh);
  }

  int get selectedFilter => _selectedFilter;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  int get totalAlerts => _totalAlerts;
  int get criticalCount => _criticalCount;
  int get gold18kCount => _gold18kCount;
  List<Map<String, dynamic>> get items => _items;

  void _onVaultRefresh() {
    loadLowStock(silent: true);
  }

  Future<void> setFilter(int index) async {
    if (_selectedFilter == index) return;
    _selectedFilter = index;
    notifyListeners();
    await loadLowStock();
  }

  Future<void> loadLowStock({bool silent = false}) async {
    if (!silent) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    }

    try {
      final data = await _api.getLowStock(
        filter: filterKeys[_selectedFilter],
      );
      final summary = data['summary'] as Map<String, dynamic>?;
      final itemsRaw = (data['items'] as List<dynamic>?) ?? [];

      _totalAlerts = (summary?['totalAlerts'] as int?) ?? itemsRaw.length;
      _criticalCount = (summary?['criticalCount'] as int?) ?? 0;
      _gold18kCount = (summary?['gold18kCount'] as int?) ?? 0;
      _items =
          itemsRaw.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      _errorMessage = null;
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>> createStockItem(Map<String, dynamic> payload) {
    return _api.createStockItem(payload);
  }

  Future<Map<String, dynamic>> restockItem(String id, {int quantity = 1}) {
    return _api.restockItem(id, quantity: quantity);
  }

  Future<Map<String, dynamic>> recordSale(String id, {int quantity = 1}) {
    return _api.recordSale(id, quantity: quantity);
  }

  Future<Map<String, dynamic>> deleteStockItem(String id) {
    return _api.deleteStockItem(id);
  }

  @override
  void dispose() {
    _session.vaultRefreshNotifier.removeListener(_onVaultRefresh);
    super.dispose();
  }
}
