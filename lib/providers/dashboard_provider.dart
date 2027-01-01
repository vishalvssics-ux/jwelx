import 'package:flutter/foundation.dart';
import 'package:flutter_jewelix_/services/api_service.dart';
import 'package:flutter_jewelix_/services/session_manager.dart';

class DashboardProvider extends ChangeNotifier {
  final ApiService _api = ApiService.instance;
  final SessionManager _session = SessionManager.instance;

  bool _isLoading = false;
  String? _errorMessage;

  String _headerSubtitle = '';
  String _initials = 'CL';
  String _totalPieces = '0';
  String _addedThisWeekLabel = '+0 this week';
  String _vaultValuation = '£0';
  String _verifiedLabel = '0% verified';
  String _lowStockSubtitle = '0 categories below threshold';
  List<Map<String, dynamic>> _recentlyAdded = [];

  DashboardProvider() {
    _syncDealerHeader();
    _session.vaultRefreshNotifier.addListener(_onVaultRefresh);
    _session.userNotifier.addListener(_syncDealerHeader);
  }

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String get headerSubtitle => _headerSubtitle;
  String get initials => _initials;
  String get totalPieces => _totalPieces;
  String get addedThisWeekLabel => _addedThisWeekLabel;
  String get vaultValuation => _vaultValuation;
  String get verifiedLabel => _verifiedLabel;
  String get lowStockSubtitle => _lowStockSubtitle;
  List<Map<String, dynamic>> get recentlyAdded => _recentlyAdded;

  void _syncDealerHeader() {
    _headerSubtitle = _session.headerSubtitle;
    _initials = _session.initials;
    notifyListeners();
  }

  void _onVaultRefresh() {
    loadDashboard(silent: true);
  }

  Future<void> loadDashboard({bool silent = false}) async {
    if (!silent) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    }

    try {
      final data = await _api.getDashboard();

      final dealer = data['dealer'] as Map<String, dynamic>?;
      final stats = data['stats'] as Map<String, dynamic>?;
      final lowStock = data['lowStockSummary'] as Map<String, dynamic>?;
      final recentRaw = (data['recentlyAdded'] as List<dynamic>?) ?? [];

      if (dealer != null) {
        _headerSubtitle =
            (dealer['headerSubtitle'] as String?) ?? _headerSubtitle;
        _initials = (dealer['initials'] as String?) ?? _initials;
      }
      if (stats != null) {
        _totalPieces = '${stats['totalPieces'] ?? 0}';
        _addedThisWeekLabel =
            (stats['addedThisWeekLabel'] as String?) ?? '+0 this week';
        _vaultValuation =
            (stats['formattedVaultValuation'] as String?) ?? '£0';
        _verifiedLabel = (stats['verifiedLabel'] as String?) ?? '0% verified';
      }
      if (lowStock != null) {
        _lowStockSubtitle = (lowStock['subtitle'] as String?) ??
            '0 categories below threshold';
      }
      _recentlyAdded = recentRaw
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

  @override
  void dispose() {
    _session.vaultRefreshNotifier.removeListener(_onVaultRefresh);
    _session.userNotifier.removeListener(_syncDealerHeader);
    super.dispose();
  }
}
