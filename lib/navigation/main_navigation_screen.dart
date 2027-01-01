import 'package:flutter/material.dart';
import 'package:flutter_jewelix_/dashboard/dashboard_screen.dart';
import 'package:flutter_jewelix_/navigation/scan_tab_screen.dart';
import 'package:flutter_jewelix_/profile%20management/profile_management.dart';
import 'package:flutter_jewelix_/providers/auth_provider.dart';
import 'package:flutter_jewelix_/recently%20added%20screen/recently_added_screen.dart';
import 'package:flutter_jewelix_/stock/low_stock.dart';
import 'package:flutter_jewelix_/theme/app_theme.dart';
import 'package:provider/provider.dart';

/// Main app shell hosting the primary screens inside a modern BottomNavigationBar.
class MainNavigationScreen extends StatefulWidget {
  final int initialIndex;

  const MainNavigationScreen({
    super.key,
    this.initialIndex = 0,
  });

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  late int _currentIndex;

  static const List<String> _titles = [
    'CaratLens',
    'Scan & Identify',
    'Low Stock',
    'Recently Added',
  ];

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(0, _titles.length - 1);
  }

  void _onTabSelected(int index) {
    if (index == _currentIndex) return;
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: AppTheme.surface,
        surfaceTintColor: AppTheme.surface,
        elevation: 0,
        titleSpacing: 16,
        title: Row(
          children: [
            Container(
              height: 36,
              width: 36,
              decoration: BoxDecoration(
                gradient: AppTheme.heroGradient,
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(
                Icons.diamond_rounded,
                color: AppTheme.accent,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _titles[_currentIndex],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.ink,
                    ),
                  ),
                  Text(
                    auth.headerSubtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.muted,
                      letterSpacing: 0.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: InkWell(
              borderRadius: BorderRadius.circular(99),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ProfileScreen()),
              ),
              child: Container(
                height: 36,
                width: 36,
                decoration: BoxDecoration(
                  color: AppTheme.primarySoft,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppTheme.primary.withValues(alpha: 0.16),
                  ),
                ),
                child: Center(
                  child: Text(
                    auth.initials,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.primary,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: IndexedStack(
          index: _currentIndex,
          children: [
            DashboardScreen(showShell: false, onTabSelected: _onTabSelected),
            ScanTabScreen(onTabSelected: _onTabSelected),
            LowStockScreen(showShell: false, onTabSelected: _onTabSelected),
            RecentlyAddedScreen(
              showShell: false,
              onTabSelected: _onTabSelected,
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppTheme.surface,
          border: const Border(top: BorderSide(color: AppTheme.border)),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0F172A).withValues(alpha: 0.04),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: _onTabSelected,
          backgroundColor: AppTheme.surface,
          surfaceTintColor: AppTheme.surface,
          indicatorColor: AppTheme.primarySoft,
          height: 68,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.dashboard_outlined, color: AppTheme.muted),
              selectedIcon: Icon(Icons.dashboard_rounded, color: AppTheme.primary),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(Icons.center_focus_strong_outlined, color: AppTheme.muted),
              selectedIcon: Icon(
                Icons.center_focus_strong_rounded,
                color: AppTheme.primary,
              ),
              label: 'Scan',
            ),
            NavigationDestination(
              icon: Icon(Icons.inventory_2_outlined, color: AppTheme.muted),
              selectedIcon: Icon(Icons.inventory_2_rounded, color: AppTheme.primary),
              label: 'Low Stock',
            ),
            NavigationDestination(
              icon: Icon(Icons.history_rounded, color: AppTheme.muted),
              selectedIcon: Icon(Icons.watch_later_rounded, color: AppTheme.primary),
              label: 'Recent',
            ),
          ],
        ),
      ),
    );
  }
}
