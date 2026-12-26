import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_jewelix_/identification%20screen/identification_scree.dart';
import 'package:flutter_jewelix_/navigation/main_navigation_screen.dart';
import 'package:flutter_jewelix_/profile%20management/profile_management.dart';
import 'package:flutter_jewelix_/services/api_config.dart';
import 'package:flutter_jewelix_/services/api_service.dart';
import 'package:flutter_jewelix_/services/session_manager.dart';

class RecentlyAddedScreen extends StatefulWidget {
  final bool showShell;
  final ValueChanged<int>? onTabSelected;

  const RecentlyAddedScreen({
    super.key,
    this.showShell = true,
    this.onTabSelected,
  });

  @override
  State<RecentlyAddedScreen> createState() => _RecentlyAddedScreenState();
}

class _RecentlyAddedScreenState extends State<RecentlyAddedScreen> {
  final TextEditingController searchController = TextEditingController();
  Timer? _searchDebounce;

  int selectedNav = 3;
  final Color primaryBlue = const Color(0xFF003FAD);

  bool isLoading = true;
  String? errorMessage;
  String addedThisWeekLabel = "0 THIS WEEK";
  List<Map<String, dynamic>> jewelleryItems = [];

  @override
  void initState() {
    super.initState();
    SessionManager.instance.vaultRefreshNotifier.addListener(_onVaultRefresh);
    _loadRecentItems();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    SessionManager.instance.vaultRefreshNotifier.removeListener(_onVaultRefresh);
    searchController.dispose();
    super.dispose();
  }

  void _onVaultRefresh() {
    _loadRecentItems(query: searchController.text, silent: true);
  }

  Future<void> _loadRecentItems({String query = '', bool silent = false}) async {
    if (!silent && mounted) {
      setState(() {
        isLoading = true;
        errorMessage = null;
      });
    }

    try {
      final data = await ApiService.instance.getRecentJewellery(query: query);
      if (!mounted) return;
      final itemsRaw = (data['items'] as List<dynamic>?) ?? [];
      setState(() {
        addedThisWeekLabel =
            (data['addedThisWeekLabel'] as String?) ?? "0 THIS WEEK";
        jewelleryItems = itemsRaw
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

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 300), () {
      _loadRecentItems(query: value);
    });
    setState(() {});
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
    final session = SessionManager.instance;
    final todayItems =
        jewelleryItems.where((item) => item['day'] == 'TODAY').toList();
    final yesterdayItems =
        jewelleryItems.where((item) => item['day'] == 'YESTERDAY').toList();
    final earlierItems = jewelleryItems
        .where((item) => item['day'] != 'TODAY' && item['day'] != 'YESTERDAY')
        .toList();

    final content = Container(
      margin: const EdgeInsets.fromLTRB(8, 2, 8, 0),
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
                  "Recently Added",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              Text(
                addedThisWeekLabel,
                style: const TextStyle(
                  fontSize: 9,
                  color: Colors.black54,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),

          const SizedBox(height: 9),

          // Search Bar
          SizedBox(
            height: 37,
            child: TextField(
              controller: searchController,
              onChanged: _onSearchChanged,
              style: const TextStyle(fontSize: 10),
              decoration: InputDecoration(
                hintText: "Search hallmark, metal, or lot ID",
                hintStyle: const TextStyle(fontSize: 10, color: Colors.grey),
                prefixIcon: const Icon(Icons.search, size: 16),
                suffixIcon: searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close, size: 15),
                        onPressed: () {
                          searchController.clear();
                          _loadRecentItems();
                          setState(() {});
                        },
                      )
                    : null,
                contentPadding: const EdgeInsets.symmetric(vertical: 8),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(4),
                ),
                filled: true,
                fillColor: Colors.white,
              ),
            ),
          ),

          const SizedBox(height: 12),

          if (errorMessage != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                errorMessage!,
                style: const TextStyle(fontSize: 10, color: Color(0xFFB91C1C)),
              ),
            ),

          // Jewellery List
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => _loadRecentItems(query: searchController.text),
              color: primaryBlue,
              child: isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Color(0xFF003FAD),
                      ),
                    )
                  : jewelleryItems.isEmpty
                      ? ListView(
                          children: const [
                            SizedBox(height: 60),
                            Center(
                              child: Text(
                                "No jewellery items found",
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey,
                                ),
                              ),
                            ),
                          ],
                        )
                      : ListView(
                          padding: EdgeInsets.zero,
                          children: [
                            if (todayItems.isNotEmpty) ...[
                              sectionHeading("TODAY"),
                              ...todayItems.map(
                                (item) => Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: jewelleryCard(item),
                                ),
                              ),
                            ],
                            if (yesterdayItems.isNotEmpty) ...[
                              sectionHeading("YESTERDAY"),
                              ...yesterdayItems.map(
                                (item) => Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: jewelleryCard(item),
                                ),
                              ),
                            ],
                            if (earlierItems.isNotEmpty) ...[
                              sectionHeading("EARLIER"),
                              ...earlierItems.map(
                                (item) => Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: jewelleryCard(item),
                                ),
                              ),
                            ],
                          ],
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
                  bottomNavItem(Icons.inventory_2_outlined, "Low Stock", 2),
                  bottomNavItem(Icons.access_time_filled, "Recent", 3),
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
          "Recently Added Jewellery",
          style: TextStyle(fontSize: 15),
        ),
      ),
      body: SafeArea(child: content),
    );
  }

  Widget sectionHeading(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 2),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 9,
          color: Colors.black54,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget jewelleryCard(Map<String, dynamic> item) {
    final name = (item['name'] as String?) ?? 'Jewellery Piece';
    final lot = (item['lotId'] as String?) ?? 'LOT-0000';
    final metal = (item['metal'] as String?) ?? 'AU-750';
    final weight = (item['weight'] as String?) ?? '';
    final verification = (item['verification'] as String?) ?? '95%';
    final price = (item['formattedPrice'] as String?) ?? '£0';
    final time = (item['time'] as String?) ?? 'Recently';
    final resolvedImage = ApiConfig.resolveImageUrl(item['imageUrl'] as String?);

    return InkWell(
      onTap: () => showItemDetails(item),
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
                height: 49,
                width: 49,
                color: const Color(0xFFDCE3E9),
                child: resolvedImage.startsWith('http')
                    ? Image.network(
                        resolvedImage,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const Icon(
                          Icons.diamond,
                          size: 27,
                          color: Color(0xFF66758A),
                        ),
                      )
                    : const Icon(
                        Icons.diamond,
                        size: 27,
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
                    [lot, metal, if (weight.isNotEmpty) weight].join(' · '),
                    style: const TextStyle(fontSize: 8, color: Colors.black54),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "AI Verified · $verification",
                    style: const TextStyle(
                      fontSize: 9,
                      color: Color(0xFF003FAD),
                    ),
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
                const SizedBox(height: 20),
                Text(
                  time,
                  style: const TextStyle(fontSize: 8, color: Colors.black54),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void showItemDetails(Map<String, dynamic> item) {
    final resolvedImage = ApiConfig.resolveImageUrl(item['imageUrl'] as String?);
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text((item['name'] as String?) ?? 'Jewellery Item'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Lot ID: ${item['lotId'] ?? '-'}"),
              Text("Metal: ${item['metal'] ?? '-'}"),
              if ((item['weight'] as String?)?.isNotEmpty == true)
                Text("Weight: ${item['weight']}"),
              Text("Price: ${item['formattedPrice'] ?? '£0'}"),
              Text("AI Verification: ${item['verification'] ?? '95%'}"),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () async {
                final id = item['id']?.toString();
                Navigator.pop(dialogContext);
                if (id == null) return;
                try {
                  await ApiService.instance.deleteJewellery(id);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Removed piece from Vault")),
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
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                _showEditItemDialog(item);
              },
              child: const Text("Edit"),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => IdentificationResultScreen(
                      imagePath:
                          resolvedImage.isNotEmpty ? resolvedImage : null,
                      jewelleryItem: item,
                      isAlreadySaved: true,
                    ),
                  ),
                );
              },
              child: const Text("View Appraisal"),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showEditItemDialog(Map<String, dynamic> item) async {
    final id = item['id']?.toString();
    if (id == null) return;

    final nameController =
        TextEditingController(text: (item['name'] as String?) ?? '');
    final priceController =
        TextEditingController(text: '${item['price'] ?? 0}');
    final notesController =
        TextEditingController(text: (item['notes'] as String?) ?? '');

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text("Edit Jewellery Piece"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: "Piece name"),
                ),
                TextField(
                  controller: priceController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: "Valuation (£)"),
                ),
                TextField(
                  controller: notesController,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: "Notes"),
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
                final updatedName = nameController.text.trim();
                if (updatedName.isEmpty) return;
                Navigator.pop(dialogContext);
                try {
                  await ApiService.instance.updateJewellery(id, {
                    'name': updatedName,
                    'price': double.tryParse(priceController.text) ??
                        (item['price'] ?? 0),
                    'notes': notesController.text.trim(),
                  });
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Jewellery piece updated")),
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
              child: const Text("Save"),
            ),
          ],
        );
      },
    );

    nameController.dispose();
    priceController.dispose();
    notesController.dispose();
  }

  Widget bottomNavItem(IconData icon, String label, int index) {
    final selected = selectedNav == index;
    return InkWell(
      onTap: () {
        setState(() => selectedNav = index);
        if (index != 3) _navigateToTab(index);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 5),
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
