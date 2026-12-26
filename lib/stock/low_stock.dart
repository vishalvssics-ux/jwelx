import 'package:flutter/material.dart';
import 'package:flutter_jewelix_/navigation/main_navigation_screen.dart';
import 'package:flutter_jewelix_/navigation/scan_flow.dart';
import 'package:flutter_jewelix_/profile%20management/profile_management.dart';
import 'package:flutter_jewelix_/services/api_service.dart';
import 'package:flutter_jewelix_/services/session_manager.dart';

class LowStockScreen extends StatefulWidget {
  final bool showShell;
  final ValueChanged<int>? onTabSelected;

  const LowStockScreen({
    super.key,
    this.showShell = true,
    this.onTabSelected,
  });

  @override
  State<LowStockScreen> createState() => _LowStockScreenState();
}

class _LowStockScreenState extends State<LowStockScreen> {
  int selectedFilter = 0;
  int selectedNav = 2;

  final Color primaryBlue = const Color(0xFF003FAD);

  bool isLoading = true;
  String? errorMessage;
  int totalAlerts = 0;
  int criticalCount = 0;
  int gold18kCount = 0;
  List<Map<String, dynamic>> stockItems = [];

  static const List<String> _filterKeys = ['all', 'critical', 'gold18k'];

  @override
  void initState() {
    super.initState();
    SessionManager.instance.vaultRefreshNotifier.addListener(_onVaultRefresh);
    _loadLowStock();
  }

  @override
  void dispose() {
    SessionManager.instance.vaultRefreshNotifier.removeListener(_onVaultRefresh);
    super.dispose();
  }

  void _onVaultRefresh() {
    _loadLowStock(silent: true);
  }

  Future<void> _loadLowStock({bool silent = false}) async {
    if (!silent && mounted) {
      setState(() {
        isLoading = true;
        errorMessage = null;
      });
    }

    try {
      final data = await ApiService.instance.getLowStock(
        filter: _filterKeys[selectedFilter],
      );
      if (!mounted) return;

      final summary = data['summary'] as Map<String, dynamic>?;
      final itemsRaw = (data['items'] as List<dynamic>?) ?? [];

      setState(() {
        totalAlerts = (summary?['totalAlerts'] as int?) ?? itemsRaw.length;
        criticalCount = (summary?['criticalCount'] as int?) ?? 0;
        gold18kCount = (summary?['gold18kCount'] as int?) ?? 0;
        stockItems =
            itemsRaw.map((e) => Map<String, dynamic>.from(e as Map)).toList();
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

  IconData _resolveIcon(String? iconName) {
    switch (iconName) {
      case 'watch_outlined':
        return Icons.watch_outlined;
      case 'earbuds_outlined':
        return Icons.earbuds_outlined;
      case 'diamond_outlined':
        return Icons.diamond_outlined;
      default:
        return Icons.diamond;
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

  Future<void> _showAddSkuDialog() async {
    final nameController = TextEditingController();
    final skuController = TextEditingController();
    final qtyController = TextEditingController(text: '1');
    final minController = TextEditingController(text: '5');

    const metalOptions = <Map<String, String>>[
      {'label': '18k Gold (AU-750)', 'metal': '18k Gold', 'code': 'AU-750'},
      {'label': 'Platinum (PT-950)', 'metal': 'Platinum', 'code': 'PT-950'},
      {'label': '14k Gold (AU-585)', 'metal': '14k Gold', 'code': 'AU-585'},
      {'label': 'Sterling Silver (AG-925)', 'metal': 'Sterling Silver', 'code': 'AG-925'},
    ];
    int selectedMetalIndex = 0;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text("Add Stock SKU"),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(labelText: "Item name"),
                    ),
                    TextField(
                      controller: skuController,
                      decoration: const InputDecoration(
                        labelText: "SKU (e.g. SKU-RNG-750)",
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<int>(
                      value: selectedMetalIndex,
                      decoration: const InputDecoration(labelText: "Metal"),
                      items: List.generate(
                        metalOptions.length,
                        (i) => DropdownMenuItem<int>(
                          value: i,
                          child: Text(metalOptions[i]['label']!),
                        ),
                      ),
                      onChanged: (val) {
                        if (val != null) {
                          setDialogState(() => selectedMetalIndex = val);
                        }
                      },
                    ),
                    TextField(
                      controller: qtyController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: "Current qty"),
                    ),
                    TextField(
                      controller: minController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: "Min threshold"),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text("Cancel"),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (nameController.text.trim().isEmpty ||
                        skuController.text.trim().isEmpty) {
                      return;
                    }
                    final chosen = metalOptions[selectedMetalIndex];
                    Navigator.pop(dialogContext);
                    try {
                      await ApiService.instance.createStockItem({
                        'name': nameController.text.trim(),
                        'sku': skuController.text.trim(),
                        'metal': chosen['metal'],
                        'metalCode': chosen['code'],
                        'quantity': int.tryParse(qtyController.text) ?? 1,
                        'minimum': int.tryParse(minController.text) ?? 5,
                      });
                      if (mounted) {
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          const SnackBar(content: Text("Stock SKU added")),
                        );
                      }
                    } on ApiException catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          SnackBar(content: Text(e.message)),
                        );
                      }
                    }
                  },
                  child: const Text("Add SKU"),
                ),
              ],
            );
          },
        );
      },
    );

    nameController.dispose();
    skuController.dispose();
    qtyController.dispose();
    minController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = SessionManager.instance;
    final content = Container(
      margin: const EdgeInsets.fromLTRB(12, 2, 12, 0),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF9F8FD),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          // Header
          Row(
            children: [
              Container(
                height: 28,
                width: 28,
                decoration: BoxDecoration(
                  color: primaryBlue,
                  borderRadius: BorderRadius.circular(5),
                ),
                child: const Icon(Icons.diamond, color: Colors.white, size: 18),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "CaratLens",
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      session.headerSubtitle,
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
              IconButton(
                tooltip: "Add SKU",
                onPressed: _showAddSkuDialog,
                icon: const Icon(Icons.add_circle_outline, size: 18),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ProfileScreen()),
                  );
                },
                child: CircleAvatar(
                  radius: 14,
                  backgroundColor: const Color(0xFFF0EFF7),
                  child: Text(
                    session.initials,
                    style: const TextStyle(fontSize: 9, color: Colors.black87),
                  ),
                ),
              ),
            ],
          ),

          const Divider(height: 18),

          Row(
            children: [
              const Expanded(
                child: Text(
                  "Low Stock Overview",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              Text(
                "$totalAlerts ALERTS",
                style: const TextStyle(
                  color: Color(0xFFB91C1C),
                  fontSize: 9,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),

          const SizedBox(height: 7),

          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              "Categories and staple SKUs below your minimum "
              "counter threshold.",
              style: TextStyle(fontSize: 10, color: Colors.black54),
            ),
          ),

          const SizedBox(height: 10),

          // Filter Buttons
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                filterButton("All ($totalAlerts)", 0),
                const SizedBox(width: 6),
                filterButton("Critical ($criticalCount)", 1),
                const SizedBox(width: 6),
                filterButton("18k Gold ($gold18kCount)", 2),
              ],
            ),
          ),

          const SizedBox(height: 10),

          if (errorMessage != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                errorMessage!,
                style: const TextStyle(fontSize: 10, color: Color(0xFFB91C1C)),
              ),
            ),

          // Stock List
          Expanded(
            child: RefreshIndicator(
              onRefresh: _loadLowStock,
              color: primaryBlue,
              child: isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Color(0xFF003FAD),
                      ),
                    )
                  : stockItems.isEmpty
                      ? ListView(
                          children: const [
                            SizedBox(height: 50),
                            Center(
                              child: Text(
                                "All stock thresholds healthy!",
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey,
                                ),
                              ),
                            ),
                          ],
                        )
                      : ListView.builder(
                          padding: EdgeInsets.zero,
                          itemCount: stockItems.length,
                          itemBuilder: (context, index) {
                            return stockCard(stockItems[index]);
                          },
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
                  bottomNavItem(Icons.dashboard_outlined, "Dashboard", 0),
                  bottomNavItem(Icons.center_focus_strong, "Scan", 1),
                  bottomNavItem(Icons.inventory_2, "Low Stock", 2),
                  bottomNavItem(Icons.access_time, "Recent", 3),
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
        title: const Text(
          "Low Stock Overview",
          style: TextStyle(fontSize: 15),
        ),
      ),
      body: SafeArea(child: content),
    );
  }

  Widget filterButton(String title, int index) {
    final selected = selectedFilter == index;
    return GestureDetector(
      onTap: () {
        if (selectedFilter == index) return;
        setState(() => selectedFilter = index);
        _loadLowStock();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? primaryBlue : Colors.white,
          border: Border.all(
            color: selected ? primaryBlue : Colors.grey.shade300,
          ),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          title,
          style: TextStyle(
            fontSize: 9,
            color: selected ? Colors.white : Colors.black87,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget stockCard(Map<String, dynamic> item) {
    final status = (item['status'] as String?) ?? 'Low';
    final critical = status == 'Critical';
    final name = (item['name'] as String?) ?? 'Stock Item';
    final sku = (item['sku'] as String?) ?? 'SKU';
    final quantity = item['quantity'] ?? 0;
    final minimum = item['minimum'] ?? 5;
    final lastSold = (item['lastSold'] as String?) ?? 'Recently';

    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                height: 43,
                width: 43,
                decoration: BoxDecoration(
                  color: const Color(0xFFE3E6E9),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Icon(
                  _resolveIcon(item['iconName'] as String?),
                  size: 25,
                  color: const Color(0xFF66758A),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      "$sku · $quantity LEFT (MIN $minimum)",
                      style: const TextStyle(
                        fontSize: 8,
                        color: Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                decoration: BoxDecoration(
                  color: critical
                      ? const Color(0xFFFADADA)
                      : const Color(0xFFFFE4AE),
                  borderRadius: BorderRadius.circular(3),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    fontSize: 9,
                    color: critical
                        ? const Color(0xFFB91C1C)
                        : const Color(0xFF9A5A00),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          const Divider(height: 1),
          const SizedBox(height: 7),
          Row(
            children: [
              Expanded(
                child: Text(
                  lastSold,
                  style: const TextStyle(fontSize: 9, color: Colors.black54),
                ),
              ),
              GestureDetector(
                onTap: () => showRestockDialog(item),
                child: const Text(
                  "Restock via Scan",
                  style: TextStyle(
                    fontSize: 10,
                    color: Color(0xFF003FAD),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void showRestockDialog(Map<String, dynamic> item) {
    final stockId = item['id']?.toString();
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text("Manage Stock Item"),
          content: Text(
            "Scan a new ${item['name']}, restock +1, record a sale (-1), or remove this SKU.",
          ),
          actions: [
            if (stockId != null)
              TextButton(
                onPressed: () async {
                  Navigator.pop(dialogContext);
                  try {
                    await ApiService.instance.deleteStockItem(stockId);
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("Stock SKU deleted")),
                      );
                    }
                  } on ApiException catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(e.message)),
                      );
                    }
                  }
                },
                child: const Text(
                  "Delete",
                  style: TextStyle(color: Colors.red),
                ),
              ),
            if (stockId != null)
              TextButton(
                onPressed: () async {
                  Navigator.pop(dialogContext);
                  try {
                    final res = await ApiService.instance.recordSale(
                      stockId,
                      quantity: 1,
                    );
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            (res['message'] as String?) ?? "Sale recorded",
                          ),
                        ),
                      );
                    }
                  } on ApiException catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(e.message)),
                      );
                    }
                  }
                },
                child: const Text("-1 Sold"),
              ),
            if (stockId != null)
              OutlinedButton(
                onPressed: () async {
                  Navigator.pop(dialogContext);
                  try {
                    final res = await ApiService.instance.restockItem(
                      stockId,
                      quantity: 1,
                    );
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            (res['message'] as String?) ?? "Stock updated",
                          ),
                        ),
                      );
                    }
                  } on ApiException catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(e.message)),
                      );
                    }
                  }
                },
                child: const Text("+1 Restock"),
              ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                ScanFlow.startCameraScan(
                  context,
                  stockItemId: stockId,
                );
              },
              child: const Text("Scan Piece"),
            ),
          ],
        );
      },
    );
  }

  Widget bottomNavItem(IconData icon, String label, int index) {
    final selected = selectedNav == index;
    return InkWell(
      onTap: () {
        setState(() => selectedNav = index);
        if (index != 2) _navigateToTab(index);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 5),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected ? primaryBlue : Colors.black54,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 8,
                color: selected ? primaryBlue : Colors.black54,
                fontWeight: selected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
