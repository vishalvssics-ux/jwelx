import 'package:flutter/material.dart';
import 'package:flutter_jewelix_/identification%20screen/identification_scree.dart';
import 'package:flutter_jewelix_/navigation/main_navigation_screen.dart';
import 'package:flutter_jewelix_/navigation/scan_flow.dart';
import 'package:flutter_jewelix_/providers/dashboard_provider.dart';
import 'package:flutter_jewelix_/services/api_config.dart';
import 'package:flutter_jewelix_/theme/app_theme.dart';
import 'package:provider/provider.dart';

class DashboardScreen extends StatefulWidget {
  final bool showShell;
  final ValueChanged<int>? onTabSelected;

  const DashboardScreen({
    super.key,
    this.showShell = true,
    this.onTabSelected,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<DashboardProvider>().loadDashboard();
      }
    });
  }

  Future<void> _loadDashboard() {
    return context.read<DashboardProvider>().loadDashboard();
  }

  void _navigateToTab(int index) {
    if (widget.onTabSelected != null) {
      widget.onTabSelected!(index);
      return;
    }
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => MainNavigationScreen(initialIndex: index),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dashboard = context.watch<DashboardProvider>();
    final isLoading = dashboard.isLoading;
    final errorMessage = dashboard.errorMessage;
    final totalPieces = dashboard.totalPieces;
    final addedThisWeekLabel = dashboard.addedThisWeekLabel;
    final vaultValuation = dashboard.vaultValuation;
    final verifiedLabel = dashboard.verifiedLabel;
    final lowStockSubtitle = dashboard.lowStockSubtitle;
    final recentlyAdded = dashboard.recentlyAdded;

    final body = RefreshIndicator(
      onRefresh: _loadDashboard,
      color: AppTheme.primary,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          if (errorMessage != null)
            Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppTheme.dangerSoft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    color: AppTheme.danger,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      errorMessage,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.danger,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _loadDashboard,
                    child: const Text(
                      'Retry',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),

          // Hero AI Scanner Banner
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: AppTheme.heroGradient,
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primary.withValues(alpha: 0.24),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.accent.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(
                          color: AppTheme.accent.withValues(alpha: 0.45),
                        ),
                      ),
                      child: const Text(
                        'AI HALLMARK & GEM ID',
                        style: TextStyle(
                          color: AppTheme.accent,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                    const Spacer(),
                    const Icon(
                      Icons.center_focus_strong_rounded,
                      color: Colors.white70,
                      size: 22,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Text(
                  'Identify & Catalog Piece',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Instant hallmark, metal purity & gemstone appraisal.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.78),
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 46,
                        child: ElevatedButton.icon(
                          onPressed: () => ScanFlow.startCameraScan(context),
                          icon: const Icon(Icons.camera_alt_rounded, size: 18),
                          label: const Text('Scan Piece'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.accent,
                            foregroundColor: const Color(0xFF0A1D4A),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SizedBox(
                        height: 46,
                        child: OutlinedButton.icon(
                          onPressed: () => ScanFlow.startGalleryUpload(context),
                          icon: const Icon(Icons.file_upload_outlined, size: 18),
                          label: const Text('Upload'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: BorderSide(
                              color: Colors.white.withValues(alpha: 0.4),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // KPI Cards
          Row(
            children: [
              Expanded(
                child: _statCard(
                  title: 'Total pieces',
                  value: isLoading ? '...' : totalPieces,
                  subtitle: addedThisWeekLabel,
                  icon: Icons.inventory_2_rounded,
                  iconBg: AppTheme.primarySoft,
                  iconColor: AppTheme.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _statCard(
                  title: 'Vault valuation',
                  value: isLoading ? '...' : vaultValuation,
                  subtitle: verifiedLabel,
                  icon: Icons.account_balance_wallet_rounded,
                  iconBg: AppTheme.accentSoft,
                  iconColor: AppTheme.accent,
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Low Stock Alert Banner
          InkWell(
            onTap: () => _navigateToTab(2),
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: AppTheme.cardDecoration(
                color: AppTheme.surface,
                borderColor: AppTheme.warning.withValues(alpha: 0.25),
              ),
              child: Row(
                children: [
                  Container(
                    height: 44,
                    width: 44,
                    decoration: BoxDecoration(
                      color: AppTheme.warningSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.warning_amber_rounded,
                      color: AppTheme.warning,
                      size: 23,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Low stock alerts',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            color: AppTheme.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          lowStockSubtitle,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppTheme.muted,
                    size: 22,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 22),

          // Recently Added Header
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Recently added',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.ink,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => _navigateToTab(3),
                child: const Text(
                  'View all',
                  style: TextStyle(
                    color: AppTheme.primaryLight,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 4),

          if (isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: AppTheme.primary,
                ),
              ),
            )
          else if (recentlyAdded.isEmpty)
            Container(
              padding: const EdgeInsets.all(22),
              decoration: AppTheme.cardDecoration(),
              child: const Column(
                children: [
                  Icon(
                    Icons.diamond_outlined,
                    size: 36,
                    color: AppTheme.muted,
                  ),
                  SizedBox(height: 10),
                  Text(
                    'No jewellery pieces cataloged yet',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.ink,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Tap Scan Piece or Upload to add your first item.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: AppTheme.muted),
                  ),
                ],
              ),
            )
          else
            ...recentlyAdded.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _jewelleryCard(item),
              ),
            ),
        ],
      ),
    );

    if (!widget.showShell) return body;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: const Text('Home Dashboard')),
      body: SafeArea(child: body),
    );
  }

  Widget _statCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AppTheme.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.muted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Container(
                height: 30,
                width: 30,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(icon, color: iconColor, size: 17),
              ),
            ],
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: AppTheme.ink,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 11.5,
              color: AppTheme.primaryLight,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _jewelleryCard(Map<String, dynamic> item) {
    final name = (item['name'] as String?) ?? 'Jewellery Piece';
    final details = (item['details'] as String?) ?? '';
    final price = (item['formattedPrice'] as String?) ?? '£0';
    final match = (item['matchLabel'] as String?) ?? '95% AI match';
    final resolvedImage = ApiConfig.resolveImageUrl(item['imageUrl'] as String?);

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => IdentificationResultScreen(
            imagePath: resolvedImage.isNotEmpty ? resolvedImage : null,
            jewelleryItem: item,
            isAlreadySaved: true,
          ),
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: AppTheme.cardDecoration(),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Container(
                height: 54,
                width: 54,
                color: AppTheme.primarySoft,
                child: resolvedImage.startsWith('http')
                    ? Image.network(
                        resolvedImage,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const Icon(
                          Icons.diamond_outlined,
                          size: 26,
                          color: AppTheme.primary,
                        ),
                      )
                    : const Icon(
                        Icons.diamond_outlined,
                        size: 26,
                        color: AppTheme.primary,
                      ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    details,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11.5, color: AppTheme.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  price,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.ink,
                  ),
                ),
                const SizedBox(height: 5),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.primarySoft,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    match,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: AppTheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
