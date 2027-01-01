import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_jewelix_/identification%20screen/identification_scree.dart';
import 'package:flutter_jewelix_/providers/jewellery_provider.dart';
import 'package:flutter_jewelix_/services/api_config.dart';
import 'package:flutter_jewelix_/services/api_service.dart';
import 'package:flutter_jewelix_/theme/app_theme.dart';
import 'package:provider/provider.dart';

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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<JewelleryProvider>().loadRecentItems();
      }
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    searchController.dispose();
    super.dispose();
  }

  Future<void> _loadRecentItems({String query = ''}) {
    return context.read<JewelleryProvider>().loadRecentItems(query: query);
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 300), () {
      _loadRecentItems(query: value);
    });
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final jewelleryProvider = context.watch<JewelleryProvider>();
    final isLoading = jewelleryProvider.isLoading;
    final errorMessage = jewelleryProvider.errorMessage;
    final addedThisWeekLabel = jewelleryProvider.addedThisWeekLabel;
    final jewelleryItems = jewelleryProvider.items;
    final todayItems = jewelleryProvider.todayItems;
    final yesterdayItems = jewelleryProvider.yesterdayItems;
    final earlierItems = jewelleryProvider.earlierItems;

    final body = Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Vault History',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.ink,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.primarySoft,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      addedThisWeekLabel,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: searchController,
                onChanged: _onSearchChanged,
                decoration: InputDecoration(
                  hintText: 'Search hallmark, metal, or lot ID',
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  suffixIcon: searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close_rounded, size: 18),
                          onPressed: () {
                            searchController.clear();
                            _loadRecentItems();
                            setState(() {});
                          },
                        )
                      : null,
                ),
              ),
              if (errorMessage != null) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.dangerSoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    errorMessage,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.danger,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => _loadRecentItems(query: searchController.text),
            color: AppTheme.primary,
            child: isLoading
                ? const Center(
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: AppTheme.primary,
                    ),
                  )
                : jewelleryItems.isEmpty
                    ? ListView(
                        padding: const EdgeInsets.all(24),
                        children: [
                          const SizedBox(height: 40),
                          Container(
                            padding: const EdgeInsets.all(28),
                            decoration: AppTheme.cardDecoration(),
                            child: const Column(
                              children: [
                                Icon(
                                  Icons.history_rounded,
                                  size: 40,
                                  color: AppTheme.muted,
                                ),
                                SizedBox(height: 10),
                                Text(
                                  'No jewellery items found',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.ink,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        children: [
                          if (todayItems.isNotEmpty) ...[
                            _sectionHeading('TODAY'),
                            ...todayItems.map(_jewelleryCard),
                          ],
                          if (yesterdayItems.isNotEmpty) ...[
                            _sectionHeading('YESTERDAY'),
                            ...yesterdayItems.map(_jewelleryCard),
                          ],
                          if (earlierItems.isNotEmpty) ...[
                            _sectionHeading('EARLIER'),
                            ...earlierItems.map(_jewelleryCard),
                          ],
                        ],
                      ),
          ),
        ),
      ],
    );

    if (!widget.showShell) return body;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: const Text('Recently Added Jewellery')),
      body: SafeArea(child: body),
    );
  }

  Widget _sectionHeading(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 8, left: 2),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: AppTheme.muted,
          letterSpacing: 1,
        ),
      ),
    );
  }

  Widget _jewelleryCard(Map<String, dynamic> item) {
    final name = (item['name'] as String?) ?? 'Jewellery Piece';
    final lot = (item['lotId'] as String?) ?? 'LOT-0000';
    final metal = (item['metal'] as String?) ?? 'AU-750';
    final weight = (item['weight'] as String?) ?? '';
    final verification = (item['verification'] as String?) ?? '95%';
    final price = (item['formattedPrice'] as String?) ?? '£0';
    final time = (item['time'] as String?) ?? 'Recently';
    final resolvedImage = ApiConfig.resolveImageUrl(item['imageUrl'] as String?);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _showItemDetails(item),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: AppTheme.cardDecoration(),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  height: 58,
                  width: 58,
                  color: AppTheme.primarySoft,
                  child: resolvedImage.startsWith('http')
                      ? Image.network(
                          resolvedImage,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const Icon(
                            Icons.diamond_outlined,
                            size: 28,
                            color: AppTheme.primary,
                          ),
                        )
                      : const Icon(
                          Icons.diamond_outlined,
                          size: 28,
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
                      [lot, metal, if (weight.isNotEmpty) weight].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.muted,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.primarySoft,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        'AI Verified · $verification',
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: AppTheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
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
                  const SizedBox(height: 18),
                  Text(
                    time,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppTheme.muted,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showItemDetails(Map<String, dynamic> item) {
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
                  await context.read<JewelleryProvider>().deleteItem(id);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Removed piece from Vault')),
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
                'Delete',
                style: TextStyle(color: AppTheme.danger),
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                _showEditItemDialog(item);
              },
              child: const Text('Edit'),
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
              child: const Text('View Appraisal'),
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
          title: const Text('Edit Jewellery Piece'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Piece name'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: priceController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Valuation (£)'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: notesController,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Notes'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final updatedName = nameController.text.trim();
                if (updatedName.isEmpty) return;
                Navigator.pop(dialogContext);
                try {
                  await context.read<JewelleryProvider>().updateItem(id, {
                    'name': updatedName,
                    'price': double.tryParse(priceController.text) ??
                        (item['price'] ?? 0),
                    'notes': notesController.text.trim(),
                  });
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Jewellery piece updated')),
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
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    nameController.dispose();
    priceController.dispose();
    notesController.dispose();
  }
}
