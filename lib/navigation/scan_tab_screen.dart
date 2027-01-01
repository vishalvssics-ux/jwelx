import 'package:flutter/material.dart';
import 'package:flutter_jewelix_/navigation/scan_flow.dart';
import 'package:flutter_jewelix_/theme/app_theme.dart';

/// Scan tab content displayed inside the main bottom navigation bar.
class ScanTabScreen extends StatelessWidget {
  final ValueChanged<int>? onTabSelected;

  const ScanTabScreen({
    super.key,
    this.onTabSelected,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: AppTheme.heroGradient,
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primary.withValues(alpha: 0.22),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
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
              const SizedBox(height: 14),
              const Text(
                'Scan & Appraise\nJewellery',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Capture with macro loupe or upload photos from your gallery for instant hallmark, gemstone, and valuation analysis.',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.8),
                  fontSize: 12.5,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        _actionCard(
          icon: Icons.camera_alt_rounded,
          iconBg: AppTheme.primarySoft,
          iconColor: AppTheme.primary,
          title: 'Scan with Macro Camera',
          subtitle: 'Full piece, hallmark, or gemstone mode',
          badge: 'LIVE',
          onTap: () => ScanFlow.startCameraScan(context),
        ),
        const SizedBox(height: 12),
        _actionCard(
          icon: Icons.photo_library_rounded,
          iconBg: AppTheme.accentSoft,
          iconColor: AppTheme.accent,
          title: 'Upload from Gallery',
          subtitle: 'Import JPG, PNG, or HEIC jewellery photos',
          badge: 'FILES',
          onTap: () => ScanFlow.startGalleryUpload(context),
        ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.accentSoft,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppTheme.accent.withValues(alpha: 0.35),
            ),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.lightbulb_outline_rounded,
                size: 20,
                color: AppTheme.accent,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pro Tip for Assay Marks',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.ink,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Use 2.0x macro zoom with torch enabled and keep the hallmark flat inside the corner brackets.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.ink,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _actionCard({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String title,
    required String subtitle,
    required String badge,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: AppTheme.cardDecoration(),
        child: Row(
          children: [
            Container(
              height: 48,
              width: 48,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: iconColor, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.ink,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(fontSize: 12, color: AppTheme.muted),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.primarySoft,
                borderRadius: BorderRadius.circular(99),
              ),
              child: Text(
                badge,
                style: const TextStyle(
                  fontSize: 10.5,
                  color: AppTheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 6),
            const Icon(Icons.chevron_right_rounded, color: AppTheme.muted),
          ],
        ),
      ),
    );
  }
}
