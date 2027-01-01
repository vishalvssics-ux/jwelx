import 'package:flutter/material.dart';
import 'package:flutter_jewelix_/navigation/scan_flow.dart';
import 'package:flutter_jewelix_/providers/stock_provider.dart';
import 'package:flutter_jewelix_/services/api_service.dart';
import 'package:flutter_jewelix_/theme/app_theme.dart';
import 'package:provider/provider.dart';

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
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<StockProvider>().loadLowStock();
      }
    });
  }

  Future<void> _loadLowStock() {
    return context.read<StockProvider>().loadLowStock();
  }

  IconData _resolveIcon(String? iconName) {
    switch (iconName) {
      case 'watch_outlined':
        return Icons.watch_rounded;
      case 'earbuds_outlined':
        return Icons.earbuds_rounded;
      case 'diamond_outlined':
        return Icons.diamond_outlined;
      default:
        return Icons.diamond_rounded;
    }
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
      {
        'label': 'Sterling Silver (AG-925)',
        'metal': 'Sterling Silver',
        'code': 'AG-925',
      },
    ];
    int selectedMetalIndex = 0;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Add Stock SKU'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(labelText: 'Item name'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: skuController,
                      decoration: const InputDecoration(
                        labelText: 'SKU (e.g. SKU-RNG-750)',
                      ),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<int>(
                      initialValue: selectedMetalIndex,
                      decoration: const InputDecoration(labelText: 'Metal'),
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
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: qtyController,
                            keyboardType: TextInputType.number,
                            decoration:
                                const InputDecoration(labelText: 'Current qty'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: minController,
                            keyboardType: TextInputType.number,
                            decoration:
                                const InputDecoration(labelText: 'Min limit'),
                          ),
                        ),
                      ],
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
                    if (nameController.text.trim().isEmpty ||
                        skuController.text.trim().isEmpty) {
                      return;
                    }
                    final chosen = metalOptions[selectedMetalIndex];
                    Navigator.pop(dialogContext);
                    try {
                      await this.context.read<StockProvider>().createStockItem({
                        'name': nameController.text.trim(),
                        'sku': skuController.text.trim(),
                        'metal': chosen['metal'],
                        'metalCode': chosen['code'],
                        'quantity': int.tryParse(qtyController.text) ?? 1,
                        'minimum': int.tryParse(minController.text) ?? 5,
                      });
                      if (mounted) {
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          const SnackBar(content: Text('Stock SKU added')),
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
                  child: const Text('Add SKU'),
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
    final stock = context.watch<StockProvider>();
    final isLoading = stock.isLoading;
    final errorMessage = stock.errorMessage;
    final totalAlerts = stock.totalAlerts;
    final criticalCount = stock.criticalCount;
    final gold18kCount = stock.gold18kCount;
    final stockItems = stock.items;

    final body = Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Text(
                              'Low Stock Alerts',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.ink,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: totalAlerts > 0
                                    ? AppTheme.dangerSoft
                                    : AppTheme.successSoft,
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Text(
                                '$totalAlerts',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: totalAlerts > 0
                                      ? AppTheme.danger
                                      : AppTheme.success,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        const Text(
                          'SKUs below your minimum counter threshold.',
                          style: TextStyle(fontSize: 12, color: AppTheme.muted),
                        ),
                      ],
                    ),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: _showAddSkuDialog,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Add'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.primarySoft,
                      foregroundColor: AppTheme.primary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _filterChip('All ($totalAlerts)', 0),
                    const SizedBox(width: 8),
                    _filterChip('Critical ($criticalCount)', 1),
                    const SizedBox(width: 8),
                    _filterChip('18k Gold ($gold18kCount)', 2),
                  ],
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
            onRefresh: _loadLowStock,
            color: AppTheme.primary,
            child: isLoading
                ? const Center(
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: AppTheme.primary,
                    ),
                  )
                : stockItems.isEmpty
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
                                  Icons.check_circle_outline_rounded,
                                  size: 42,
                                  color: AppTheme.success,
                                ),
                                SizedBox(height: 12),
                                Text(
                                  'All stock thresholds healthy!',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.ink,
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'Pull down to refresh or add a new SKU above.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        itemCount: stockItems.length,
                        itemBuilder: (context, index) =>
                            _stockCard(stockItems[index]),
                      ),
          ),
        ),
      ],
    );

    if (!widget.showShell) return body;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: const Text('Low Stock Overview')),
      body: SafeArea(child: body),
    );
  }

  Widget _filterChip(String title, int index) {
    final selected = context.watch<StockProvider>().selectedFilter == index;
    return ChoiceChip(
      label: Text(title),
      selected: selected,
      onSelected: (_) => context.read<StockProvider>().setFilter(index),
      selectedColor: AppTheme.primary,
      backgroundColor: AppTheme.surface,
      side: BorderSide(color: selected ? AppTheme.primary : AppTheme.border),
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: selected ? Colors.white : AppTheme.ink,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)),
      showCheckmark: false,
    );
  }

  Widget _stockCard(Map<String, dynamic> item) {
    final status = (item['status'] as String?) ?? 'Low';
    final critical = status == 'Critical';
    final name = (item['name'] as String?) ?? 'Stock Item';
    final sku = (item['sku'] as String?) ?? 'SKU';
    final quantity = (item['quantity'] as num?)?.toDouble() ?? 0;
    final minimum = ((item['minimum'] as num?)?.toDouble() ?? 5).clamp(1, 9999);
    final ratio = (quantity / minimum).clamp(0.0, 1.0);
    final lastSold = (item['lastSold'] as String?) ?? 'Recently';

    final statusColor = critical ? AppTheme.danger : AppTheme.warning;
    final statusBg = critical ? AppTheme.dangerSoft : AppTheme.warningSoft;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: AppTheme.cardDecoration(),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                height: 48,
                width: 48,
                decoration: BoxDecoration(
                  color: statusBg,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  _resolveIcon(item['iconName'] as String?),
                  size: 24,
                  color: statusColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.ink,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '$sku · ${quantity.toInt()} left (min ${minimum.toInt()})',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.muted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusBg,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    fontSize: 11,
                    color: statusColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 6,
              backgroundColor: const Color(0xFFEDF0F7),
              valueColor: AlwaysStoppedAnimation<Color>(statusColor),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  lastSold,
                  style: const TextStyle(fontSize: 11.5, color: AppTheme.muted),
                ),
              ),
              InkWell(
                onTap: () => _showRestockDialog(item),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.primarySoft,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Manage / Restock',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showRestockDialog(Map<String, dynamic> item) {
    final stockId = item['id']?.toString();
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text((item['name'] as String?) ?? 'Manage Stock Item'),
          content: Text(
            'Scan a new ${item['name']}, restock +1, record a sale (-1), or remove this SKU.',
          ),
          actions: [
            if (stockId != null)
              TextButton(
                onPressed: () async {
                  Navigator.pop(dialogContext);
                  try {
                    await context
                        .read<StockProvider>()
                        .deleteStockItem(stockId);
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Stock SKU deleted')),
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
            if (stockId != null)
              TextButton(
                onPressed: () async {
                  Navigator.pop(dialogContext);
                  try {
                    final res = await context
                        .read<StockProvider>()
                        .recordSale(stockId, quantity: 1);
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            (res['message'] as String?) ?? 'Sale recorded',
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
                child: const Text('-1 Sold'),
              ),
            if (stockId != null)
              OutlinedButton(
                onPressed: () async {
                  Navigator.pop(dialogContext);
                  try {
                    final res = await context
                        .read<StockProvider>()
                        .restockItem(stockId, quantity: 1);
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            (res['message'] as String?) ?? 'Stock updated',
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
                child: const Text('+1 Restock'),
              ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                ScanFlow.startCameraScan(context, stockItemId: stockId);
              },
              child: const Text('Scan Piece'),
            ),
          ],
        );
      },
    );
  }
}
