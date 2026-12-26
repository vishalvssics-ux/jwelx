import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_jewelix_/services/api_config.dart';
import 'package:flutter_jewelix_/services/api_service.dart';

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
  final Color primaryBlue = const Color(0xFF003FAD);
  bool isSaving = false;

  Map<String, dynamic> get _resultMap {
    if (widget.scanData != null &&
        widget.scanData!['result'] is Map<String, dynamic>) {
      return widget.scanData!['result'] as Map<String, dynamic>;
    }
    return widget.jewelleryItem ?? <String, dynamic>{};
  }

  String get _matchLabel {
    final confidence =
        _resultMap['matchConfidence'] ?? _resultMap['aiConfidence'] ?? 98;
    return "$confidence% MATCH";
  }

  String get _subtitle {
    final explicit = _resultMap['subtitle'] as String?;
    if (explicit != null && explicit.isNotEmpty) return explicit;
    final category = (_resultMap['category'] as String?) ?? 'ESTATE RING';
    final era = (_resultMap['era'] as String?) ?? '';
    return era.isNotEmpty ? "$category · $era" : category;
  }

  String get _title {
    return (_resultMap['title'] as String?) ??
        (_resultMap['name'] as String?) ??
        "18k Ceylon Sapphire & Diamond Cluster";
  }

  String get _estimatedPriceLabel {
    final explicit = _resultMap['estimatedRangeDisplay'] as String?;
    if (explicit != null && explicit.isNotEmpty) return explicit;

    final currency = (_resultMap['currency'] as String?) ?? '£';
    final minVal = _resultMap['estimatedMin'];
    final maxVal = _resultMap['estimatedMax'];
    if (minVal is num && maxVal is num && minVal > 0 && maxVal > 0) {
      return "Est. $currency$minVal – $currency$maxVal";
    }
    final formatted = _resultMap['formattedPrice'] as String?;
    if (formatted != null && formatted.isNotEmpty) return formatted;
    return "Est. £4,600 – £5,100";
  }

  String get _metalPurity =>
      (_resultMap['metalPurity'] as String?) ??
      (_resultMap['metal'] as String?) ??
      "18K GOLD (AU-750)";

  String get _primaryStone =>
      (_resultMap['primaryStone'] as String?) ?? "SAPPHIRE · 1.60 CT";

  String get _accentStones =>
      (_resultMap['accentStones'] as String?) ?? "12 DIAMONDS · 0.50 CT";

  String get _hallmark =>
      (_resultMap['hallmark'] as String?) ?? "LONDON · 1965";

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

    setState(() => isSaving = true);
    try {
      final scanId = widget.scanData?['_id']?.toString();
      if (scanId != null && scanId.isNotEmpty) {
        await ApiService.instance.saveScanToVault(
          scanId,
          stockItemId: widget.stockItemId,
        );
      } else {
        await ApiService.instance.createJewellery({
          'name': (_resultMap['shortName'] as String?) ?? _title,
          'title': _title,
          'category': (_resultMap['category'] as String?) ?? 'ESTATE RING',
          'era': (_resultMap['era'] as String?) ?? '',
          'metal': (_resultMap['metalCode'] as String?) ?? 'AU-750',
          'metalPurity': _metalPurity,
          'weight': (_resultMap['weight'] as String?) ?? '2.10 CT',
          'primaryStone': _primaryStone,
          'accentStones': _accentStones,
          'hallmark': _hallmark,
          'price': _resultMap['recommendedPrice'] ?? 4850,
          'estimatedMin': _resultMap['estimatedMin'] ?? 4600,
          'estimatedMax': _resultMap['estimatedMax'] ?? 5100,
          'aiConfidence': _resultMap['matchConfidence'] ?? 98,
          'imageUrl': _resolvedImage ?? '',
        });
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.stockItemId != null
                ? "Piece saved to Vault & stock restocked!"
                : "Jewellery saved to Vault!",
          ),
        ),
      );
      Navigator.pop(context, 'saved');
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message),
            backgroundColor: const Color(0xFFB91C1C),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final displayImage = _resolvedImage;

    return Scaffold(
      backgroundColor: const Color(0xFF191A20),
      appBar: AppBar(
        backgroundColor: const Color(0xFF191A20),
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          "Identification Result",
          style: TextStyle(fontSize: 15),
        ),
      ),
      body: SafeArea(
        child: Container(
          margin: const EdgeInsets.fromLTRB(12, 2, 12, 5),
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
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back, size: 18),
                  ),
                  const Expanded(
                    child: Text(
                      "Identification Result",
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F1FA),
                      border: Border.all(color: Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      _matchLabel,
                      style: const TextStyle(
                        fontSize: 8,
                        color: Color(0xFF003FAD),
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                ],
              ),

              const Divider(height: 10),
              const SizedBox(height: 5),

              // Jewellery Identification Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: Container(
                        height: 64,
                        width: 64,
                        color: const Color(0xFFE2E6E8),
                        child: displayImage != null && displayImage.isNotEmpty
                            ? (displayImage.startsWith('http')
                                ? Image.network(
                                    displayImage,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => const Icon(
                                      Icons.diamond,
                                      size: 35,
                                      color: Color(0xFF65758B),
                                    ),
                                  )
                                : Image.file(
                                    File(displayImage),
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => const Icon(
                                      Icons.diamond,
                                      size: 35,
                                      color: Color(0xFF65758B),
                                    ),
                                  ))
                            : const Icon(
                                Icons.diamond,
                                size: 35,
                                color: Color(0xFF65758B),
                              ),
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _subtitle,
                            style: const TextStyle(
                              fontSize: 9,
                              color: Color(0xFF827448),
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _title,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            _estimatedPriceLabel,
                            style: const TextStyle(
                              fontSize: 10,
                              color: Color(0xFF003FAD),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // AI Appraisal Breakdown
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "AI Appraisal Breakdown",
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 9),
                    Row(
                      children: [
                        Expanded(
                          child: appraisalBox("Metal & Purity", _metalPurity),
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: appraisalBox("Primary Stone", _primaryStone),
                        ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    Row(
                      children: [
                        Expanded(
                          child: appraisalBox("Accent Stones", _accentStones),
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: appraisalBox("Hallmark", _hallmark),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const Spacer(),
              const Divider(),
              const SizedBox(height: 5),

              // Bottom Buttons
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 39,
                      child: OutlinedButton(
                        onPressed: isSaving
                            ? null
                            : () {
                                if (widget.isAlreadySaved) {
                                  Navigator.pop(context);
                                } else {
                                  Navigator.pop(context, 'scan_another');
                                }
                              },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.black87,
                          backgroundColor: Colors.white,
                          side: BorderSide(color: Colors.grey.shade300),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        child: Text(
                          widget.isAlreadySaved ? "Back to Home" : "Scan Another",
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: SizedBox(
                      height: 39,
                      child: ElevatedButton(
                        onPressed: isSaving ? null : _handleSaveToVault,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryBlue,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        child: isSaving
                            ? const SizedBox(
                                height: 16,
                                width: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                widget.isAlreadySaved
                                    ? "Saved in Vault"
                                    : (widget.stockItemId != null
                                        ? "Save & Restock"
                                        : "Save to Vault"),
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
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
      ),
    );
  }

  Widget appraisalBox(String title, String value) {
    return Container(
      height: 43,
      padding: const EdgeInsets.all(7),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F2FA),
        border: Border.all(color: const Color(0xFFE1DFEA)),
        borderRadius: BorderRadius.circular(3),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 8, color: Colors.black54),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 8,
              color: Colors.black87,
              fontFamily: 'monospace',
            ),
          ),
        ],
      ),
    );
  }
}
