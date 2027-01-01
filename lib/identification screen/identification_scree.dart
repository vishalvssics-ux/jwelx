import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_jewelix_/providers/scan_provider.dart';
import 'package:flutter_jewelix_/services/api_config.dart';
import 'package:flutter_jewelix_/services/api_service.dart';
import 'package:flutter_jewelix_/theme/app_theme.dart';
import 'package:provider/provider.dart';

class IdentificationResultScreen extends StatefulWidget {
  final String? imagePath;
  final Map<String, dynamic>? scanData;
  final Map<String, dynamic>? jewelleryItem;
  final String? stockItemId;
  final bool isAlreadySaved;

  const IdentificationResultScreen({
    super.key,
    this.imagePath,
    this.scanData,
    this.jewelleryItem,
    this.stockItemId,
    this.isAlreadySaved = false,
  });

  @override
  State<IdentificationResultScreen> createState() =>
      _IdentificationResultScreenState();
}

class _IdentificationResultScreenState
    extends State<IdentificationResultScreen> {
  Map<String, dynamic> get _resultMap {
    if (widget.scanData != null &&
        widget.scanData!['result'] is Map<String, dynamic>) {
      return widget.scanData!['result'] as Map<String, dynamic>;
    }
    return widget.jewelleryItem ?? <String, dynamic>{};
  }

  String get _matchLabel {
    final confidence =
        _resultMap['matchConfidence'] ?? _resultMap['aiConfidence'];
    return confidence != null ? '$confidence% MATCH' : 'AI MATCH';
  }

  String get _subtitle {
    final explicit = _resultMap['subtitle'] as String?;
    if (explicit != null && explicit.isNotEmpty) return explicit;
    final category = (_resultMap['category'] as String?) ?? '';
    final era = (_resultMap['era'] as String?) ?? '';
    if (category.isNotEmpty && era.isNotEmpty) return '$category · $era';
    return category.isNotEmpty ? category : era;
  }

  String get _title {
    return (_resultMap['title'] as String?) ??
        (_resultMap['name'] as String?) ??
        'Jewellery Piece';
  }

  String get _estimatedPriceLabel {
    final explicit = _resultMap['estimatedRangeDisplay'] as String?;
    if (explicit != null && explicit.isNotEmpty) return explicit;

    final currency = (_resultMap['currency'] as String?) ?? '£';
    final minVal = _resultMap['estimatedMin'];
    final maxVal = _resultMap['estimatedMax'];
    if (minVal is num && maxVal is num && minVal > 0 && maxVal > 0) {
      return 'Est. $currency$minVal – $currency$maxVal';
    }
    final formatted = _resultMap['formattedPrice'] as String?;
    if (formatted != null && formatted.isNotEmpty) return formatted;
    return 'Pending valuation';
  }

  String get _metalPurity =>
      (_resultMap['metalPurity'] as String?) ??
      (_resultMap['metal'] as String?) ??
      '-';

  String get _primaryStone => (_resultMap['primaryStone'] as String?) ?? '-';
  String get _accentStones => (_resultMap['accentStones'] as String?) ?? '-';
  String get _hallmark => (_resultMap['hallmark'] as String?) ?? '-';

  String? get _resolvedImage {
    final candidate = widget.imagePath ??
        (widget.scanData?['imageUrl'] as String?) ??
        (widget.jewelleryItem?['imageUrl'] as String?);
    if (candidate == null || candidate.isEmpty) return null;
    return ApiConfig.resolveImageUrl(candidate);
  }

  Future<void> _handleSaveToVault() async {
    if (widget.isAlreadySaved) {
      Navigator.pop(context);
      return;
    }

    final scanProvider = context.read<ScanProvider>();
    try {
      final scanId = widget.scanData?['_id']?.toString();
      if (scanId != null && scanId.isNotEmpty) {
        await scanProvider.saveScanToVault(
          scanId,
          stockItemId: widget.stockItemId,
        );
      } else {
        await scanProvider.saveJewelleryDirect({
          'name': (_resultMap['shortName'] as String?) ?? _title,
          'title': _title,
          'category': (_resultMap['category'] as String?) ?? '',
          'era': (_resultMap['era'] as String?) ?? '',
          'metal': (_resultMap['metalCode'] as String?) ?? '',
          'metalPurity': _metalPurity,
          'weight': (_resultMap['weight'] as String?) ?? '',
          'primaryStone': _primaryStone,
          'accentStones': _accentStones,
          'hallmark': _hallmark,
          'price': _resultMap['recommendedPrice'] ?? 0,
          'estimatedMin': _resultMap['estimatedMin'] ?? 0,
          'estimatedMax': _resultMap['estimatedMax'] ?? 0,
          'aiConfidence': _resultMap['matchConfidence'] ?? 0,
          'imageUrl': _resolvedImage ?? '',
        });
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.stockItemId != null
                ? 'Piece saved to Vault & stock restocked!'
                : 'Jewellery saved to Vault!',
          ),
        ),
      );
      Navigator.pop(context, 'saved');
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message),
            backgroundColor: AppTheme.danger,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSaving = context.watch<ScanProvider>().isSaving;
    final displayImage = _resolvedImage;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Identification Result'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.accentSoft,
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(
                    color: AppTheme.accent.withValues(alpha: 0.45),
                  ),
                ),
                child: Text(
                  _matchLabel,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.accent,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            children: [
              // Piece Summary Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: AppTheme.cardDecoration(radius: 20),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        height: 76,
                        width: 76,
                        color: AppTheme.primarySoft,
                        child: displayImage != null && displayImage.isNotEmpty
                            ? (displayImage.startsWith('http')
                                ? Image.network(
                                    displayImage,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => const Icon(
                                      Icons.diamond_outlined,
                                      size: 36,
                                      color: AppTheme.primary,
                                    ),
                                  )
                                : Image.file(
                                    File(displayImage),
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => const Icon(
                                      Icons.diamond_outlined,
                                      size: 36,
                                      color: AppTheme.primary,
                                    ),
                                  ))
                            : const Icon(
                                Icons.diamond_outlined,
                                size: 36,
                                color: AppTheme.primary,
                              ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (_subtitle.isNotEmpty)
                            Text(
                              _subtitle,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppTheme.accent,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.4,
                              ),
                            ),
                          const SizedBox(height: 4),
                          Text(
                            _title,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.ink,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _estimatedPriceLabel,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppTheme.primaryLight,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // AI Appraisal Breakdown Grid
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: AppTheme.cardDecoration(radius: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'AI Appraisal Breakdown',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.ink,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _appraisalBox('Metal & Purity', _metalPurity),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _appraisalBox('Primary Stone', _primaryStone),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _appraisalBox('Accent Stones', _accentStones),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _appraisalBox('Hallmark', _hallmark),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const Spacer(),

              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 50,
                      child: OutlinedButton(
                        onPressed: isSaving
                            ? null
                            : () => Navigator.pop(
                                  context,
                                  widget.isAlreadySaved ? null : 'scan_another',
                                ),
                        child: Text(
                          widget.isAlreadySaved ? 'Back' : 'Scan Another',
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SizedBox(
                      height: 50,
                      child: ElevatedButton(
                        onPressed: isSaving ? null : _handleSaveToVault,
                        child: isSaving
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                widget.isAlreadySaved
                                    ? 'Saved in Vault'
                                    : (widget.stockItemId != null
                                        ? 'Save & Restock'
                                        : 'Save to Vault'),
                              ),
                      ),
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

  Widget _appraisalBox(String title, String value) {
    return Container(
      constraints: const BoxConstraints(minHeight: 62),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 11,
              color: AppTheme.muted,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              color: AppTheme.ink,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
