import 'package:flutter/foundation.dart';
import 'package:flutter_jewelix_/services/api_service.dart';
import 'package:flutter_jewelix_/services/session_manager.dart';

class JewelleryProvider extends ChangeNotifier {
  final ApiService _api = ApiService.instance;
  final SessionManager _session = SessionManager.instance;

  bool _isLoading = false;
  String? _errorMessage;
  String _addedThisWeekLabel = '0 THIS WEEK';
  String _currentQuery = '';
  List<Map<String, dynamic>> _items = [];

  JewelleryProvider() {
    _session.vaultRefreshNotifier.addListener(_onVaultRefresh);
  }

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String get addedThisWeekLabel => _addedThisWeekLabel;
  String get currentQuery => _currentQuery;
  List<Map<String, dynamic>> get items => _items;

  List<Map<String, dynamic>> get todayItems =>
      _items.where((item) => item['day'] == 'TODAY').toList();

  List<Map<String, dynamic>> get yesterdayItems =>
      _items.where((item) => item['day'] == 'YESTERDAY').toList();

  List<Map<String, dynamic>> get earlierItems => _items
      .where((item) => item['day'] != 'TODAY' && item['day'] != 'YESTERDAY')
      .toList();

  void _onVaultRefresh() {
    loadRecentItems(query: _currentQuery, silent: true);
  }

  Future<void> loadRecentItems({String query = '', bool silent = false}) async {
    _currentQuery = query;
    if (!silent) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    }

    try {
      final data = await _api.getRecentJewellery(query: query);
      final itemsRaw = (data['items'] as List<dynamic>?) ?? [];
      _addedThisWeekLabel =
          (data['addedThisWeekLabel'] as String?) ?? '0 THIS WEEK';
      _items = itemsRaw
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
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

  Future<Map<String, dynamic>> createItem(Map<String, dynamic> payload) {
    return _api.createJewellery(payload);
  }

  Future<Map<String, dynamic>> updateItem(
    String id,
    Map<String, dynamic> payload,
  ) {
    return _api.updateJewellery(id, payload);
  }

  Future<Map<String, dynamic>> deleteItem(String id) {
    return _api.deleteJewellery(id);
  }

  @override
  void dispose() {
    _session.vaultRefreshNotifier.removeListener(_onVaultRefresh);
    super.dispose();
  }
}
