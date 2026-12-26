import 'package:flutter/material.dart';
import 'package:flutter_jewelix_/identification%20screen/identification_scree.dart';
import 'package:flutter_jewelix_/navigation/main_navigation_screen.dart';
import 'package:flutter_jewelix_/navigation/scan_flow.dart';
import 'package:flutter_jewelix_/profile%20management/profile_management.dart';
import 'package:flutter_jewelix_/services/api_config.dart';
import 'package:flutter_jewelix_/services/api_service.dart';
import 'package:flutter_jewelix_/services/session_manager.dart';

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
  int selectedIndex = 0;
  final Color primaryBlue = const Color(0xFF003FAD);

  bool isLoading = true;
  String? errorMessage;

  String headerSubtitle = "";
  String initials = "CL";
  String totalPieces = "0";
  String addedThisWeekLabel = "+0 this week";
  String vaultValuation = "£0";
  String verifiedLabel = "0% verified";
  String lowStockSubtitle = "0 categories below threshold";
  List<Map<String, dynamic>> recentlyAdded = [];

  @override
  void initState() {
    super.initState();
    _syncDealerHeader();
    SessionManager.instance.vaultRefreshNotifier.addListener(_onVaultRefresh);
    SessionManager.instance.userNotifier.addListener(_syncDealerHeader);
    _loadDashboard();
  }

  @override
  void dispose() {
    SessionManager.instance.vaultRefreshNotifier.removeListener(_onVaultRefresh);
    SessionManager.instance.userNotifier.removeListener(_syncDealerHeader);
    super.dispose();
  }

  void _syncDealerHeader() {
    if (!mounted) return;
    setState(() {
      headerSubtitle = SessionManager.instance.headerSubtitle;
      initials = SessionManager.instance.initials;
    });
  }

  void _onVaultRefresh() {
    _loadDashboard(silent: true);
  }

  Future<void> _loadDashboard({bool silent = false}) async {
    if (!silent && mounted) {
      setState(() {
        isLoading = true;
        errorMessage = null;
      });
    }

    try {
      final data = await ApiService.instance.getDashboard();
      if (!mounted) return;

      final dealer = data['dealer'] as Map<String, dynamic>?;
      final stats = data['stats'] as Map<String, dynamic>?;
      final lowStock = data['lowStockSummary'] as Map<String, dynamic>?;
      final recentRaw = (data['recentlyAdded'] as List<dynamic>?) ?? [];

      setState(() {
        if (dealer != null) {
          headerSubtitle =
              (dealer['headerSubtitle'] as String?) ?? headerSubtitle;
          initials = (dealer['initials'] as String?) ?? initials;
        }
        if (stats != null) {
          totalPieces = "${stats['totalPieces'] ?? 0}";
          addedThisWeekLabel =
              (stats['addedThisWeekLabel'] as String?) ?? "+0 this week";
          vaultValuation =
              (stats['formattedVaultValuation'] as String?) ?? "£0";
          verifiedLabel = (stats['verifiedLabel'] as String?) ?? "0% verified";
        }
        if (lowStock != null) {
          lowStockSubtitle = (lowStock['subtitle'] as String?) ??
              "0 categories below threshold";
        }
        recentlyAdded = recentRaw
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        isLoading = false;
        errorMessage = null;
      });
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          isLoading = false;
          errorMessage = e.message;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          isLoading = false;
          errorMessage = e.toString();
        });
      }
    }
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
    final content = Container(
      margin: const EdgeInsets.fromLTRB(12, 2, 12, 0),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF9F8FD),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Expanded(
            child: RefreshIndicator(
              onRefresh: _loadDashboard,
              color: primaryBlue,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header
                    Row(
                      children: [
                        Container(
                          height: 29,
                          width: 29,
                          decoration: BoxDecoration(
                            color: primaryBlue,
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: const Icon(
                            Icons.diamond,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                "CaratLens",
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                              Text(
                                headerSubtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 8,
                                  color: Colors.black54,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const ProfileScreen(),
                              ),
                            );
                          },
                          child: CircleAvatar(
                            radius: 14,
                            backgroundColor: const Color(0xFFF0EFF7),
                            child: Text(
                              initials,
                              style: const TextStyle(
                                fontSize: 9,
                                color: Colors.black87,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const Divider(height: 18),

                    if (errorMessage != null)
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFCE3E3),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                errorMessage!,
                                style: const TextStyle(
                                  fontSize: 9,
                                  color: Color(0xFFB91C1C),
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: _loadDashboard,
                              child: const Text(
                                "Retry",
                                style: TextStyle(fontSize: 9),
                              ),
                            ),
                          ],
                        ),
                      ),

                    // Identify and Catalog Section
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: primaryBlue,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Expanded(
                                child: Text(
                                  "AI HALLMARK & GEM ID",
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 9,
                                    letterSpacing: 1,
                                  ),
                                ),
                              ),
                              Icon(
                                Icons.center_focus_strong,
                                color: Colors.white,
                                size: 18,
                              ),
                            ],
                          ),
                          const Text(
                            "Identify & Catalog Piece",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: SizedBox(
                                  height: 38,
                                  child: ElevatedButton.icon(
                                    onPressed: () {
                                      ScanFlow.startCameraScan(context);
                                    },
                                    icon: const Icon(
                                      Icons.camera_alt_outlined,
                                      size: 14,
                                    ),
                                    label: const Text(
                                      "Scan Piece",
                                      style: TextStyle(fontSize: 10),
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.white,
                                      foregroundColor: const Color(0xFF003FAD),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 7),
                              Expanded(
                                child: SizedBox(
                                  height: 38,
                                  child: OutlinedButton.icon(
                                    onPressed: () {
                                      ScanFlow.startGalleryUpload(context);
                                    },
                                    icon: const Icon(
                                      Icons.file_upload_outlined,
                                      size: 14,
                                    ),
                                    label: const Text(
                                      "Upload",
                                      style: TextStyle(fontSize: 10),
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: Colors.white,
                                      side: const BorderSide(
                                        color: Colors.white38,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(4),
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

                    const SizedBox(height: 12),

                    // Statistics Cards
                    Row(
                      children: [
                        Expanded(
                          child: statisticCard(
                            "Total pieces",
                            isLoading ? "..." : totalPieces,
                            addedThisWeekLabel,
                            Icons.inventory_2_outlined,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: statisticCard(
                            "Vault valuation",
                            isLoading ? "..." : vaultValuation,
                            verifiedLabel,
                            Icons.account_balance_wallet_outlined,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    // Low Stock Alerts
                    InkWell(
                      onTap: () => _navigateToTab(2),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF4F1FC),
                          border: Border.all(
                            color: const Color(0xFFE0DCEC),
                          ),
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: Row(
                          children: [
                            Container(
                              height: 32,
                              width: 32,
                              decoration: BoxDecoration(
                                color: const Color(0xFFF2B66F),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Icon(
                                Icons.inventory_2_outlined,
                                color: Color(0xFF8B5217),
                                size: 17,
                              ),
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    "Low stock alerts",
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 11,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    lowStockSubtitle,
                                    style: const TextStyle(
                                      fontSize: 9,
                                      color: Colors.black54,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.chevron_right, size: 17),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Recently Added Heading
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            "Recently added",
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () => _navigateToTab(3),
                          child: const Text(
                            "View all",
                            style: TextStyle(
                              color: Color(0xFF003FAD),
                              fontSize: 9,
                            ),
                          ),
                        ),
                      ],
                    ),

                    if (isLoading)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 20),
                        child: Center(
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Color(0xFF003FAD),
                          ),
                        ),
                      )
                    else if (recentlyAdded.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          border: Border.all(color: Colors.grey.shade300),
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: const Text(
                          "No jewellery pieces cataloged yet. Tap Scan Piece or Upload to add your first item.",
                          style: TextStyle(fontSize: 10, color: Colors.black54),
                        ),
                      )
                    else
                      ...recentlyAdded.map(
                        (item) => Padding(
                          padding: const EdgeInsets.only(bottom: 7),
                          child: jewelleryCard(item),
                        ),
                      ),

                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
          ),

          if (widget.showShell)
            Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Color(0xFFE0DFE5))),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  bottomNavItem(Icons.dashboard, "Dashboard", 0),
                  bottomNavItem(Icons.center_focus_strong, "Scan", 1),
                  bottomNavItem(Icons.inventory_2_outlined, "Low Stock", 2),
                  bottomNavItem(Icons.history, "Recent", 3),
                ],
              ),
            ),
        ],
      ),
    );

    if (!widget.showShell) {
      return content;
    }

    return Scaffold(
      backgroundColor: const Color(0xFF191A20),
      appBar: AppBar(
        backgroundColor: const Color(0xFF191A20),
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text("Home Dashboard", style: TextStyle(fontSize: 15)),
      ),
      body: SafeArea(child: content),
    );
  }

  Widget statisticCard(
    String title,
    String value,
    String subtitle,
    IconData icon,
  ) {
    return Container(
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 9, color: Colors.black54),
          ),
          const SizedBox(height: 5),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            subtitle,
            style: const TextStyle(fontSize: 9, color: Color(0xFF003FAD)),
          ),
        ],
      ),
    );
  }

  Widget jewelleryCard(Map<String, dynamic> item) {
    final name = (item['name'] as String?) ?? 'Jewellery Piece';
    final details = (item['details'] as String?) ?? '';
    final price = (item['formattedPrice'] as String?) ?? '£0';
    final match = (item['matchLabel'] as String?) ?? '95% AI match';
    final resolvedImage = ApiConfig.resolveImageUrl(item['imageUrl'] as String?);

    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => IdentificationResultScreen(
              imagePath: resolvedImage.isNotEmpty ? resolvedImage : null,
              jewelleryItem: item,
              isAlreadySaved: true,
            ),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(7),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: Container(
                height: 43,
                width: 43,
                color: const Color(0xFFD7DFE9),
                child: resolvedImage.startsWith('http')
                    ? Image.network(
                        resolvedImage,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const Icon(
                          Icons.diamond,
                          size: 25,
                          color: Color(0xFF66758A),
                        ),
                      )
                    : const Icon(
                        Icons.diamond,
                        size: 25,
                        color: Color(0xFF66758A),
                      ),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    details,
                    style: const TextStyle(fontSize: 8, color: Colors.black54),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  price,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  match,
                  style: const TextStyle(
                    fontSize: 8,
                    color: Color(0xFF003FAD),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget bottomNavItem(IconData icon, String label, int index) {
    final isSelected = selectedIndex == index;
    return InkWell(
      onTap: () {
        setState(() => selectedIndex = index);
        if (index != 0) _navigateToTab(index);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 5),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 17,
              color: isSelected ? primaryBlue : Colors.black54,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 8,
                color: isSelected ? primaryBlue : Colors.black54,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
