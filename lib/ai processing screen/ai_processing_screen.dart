import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_jewelix_/providers/scan_provider.dart';
import 'package:flutter_jewelix_/services/api_service.dart';
import 'package:flutter_jewelix_/theme/app_theme.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';

class AIProcessingScreen extends StatefulWidget {
  final String imagePath;
  final String captureMode;
  final double zoomLevel;
  final bool enhanced;
  final int rotation;

  const AIProcessingScreen({
    super.key,
    required this.imagePath,
    this.captureMode = 'Full Piece',
    this.zoomLevel = 2.0,
    this.enhanced = false,
    this.rotation = 0,
  });

  @override
  State<AIProcessingScreen> createState() => _AIProcessingScreenState();
}

class _AIProcessingScreenState extends State<AIProcessingScreen>
    with SingleTickerProviderStateMixin {
  double progress = 0.20;
  Timer? analysisTimer;
  late AnimationController scanController;

  bool metalCompleted = false;
  bool gemstoneRunning = true;
  bool valuationCompleted = false;
  bool isCancelled = false;

  String metalDetectedLabel = 'SCANNING';
  String gemstoneLabel = 'RUNNING';
  String valuationLabel = 'QUEUED';

  String? errorMessage;
  Map<String, dynamic>? completedScan;
  String? activeScanId;
  http.Client? _uploadClient;

  @override
  void initState() {
    super.initState();
    scanController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _startAnalysis();
  }

  void _startAnalysis() {
    setState(() {
      errorMessage = null;
      progress = 0.25;
      metalCompleted = false;
      gemstoneRunning = true;
      valuationCompleted = false;
      metalDetectedLabel = 'SCANNING';
      gemstoneLabel = 'RUNNING';
      valuationLabel = 'QUEUED';
    });

    analysisTimer?.cancel();
    analysisTimer = Timer.periodic(
      const Duration(milliseconds: 120),
      (timer) {
        if (!mounted || isCancelled) {
          timer.cancel();
          return;
        }
        setState(() {
          if (completedScan == null) {
            if (progress < 0.85) progress += 0.03;
            if (progress >= 0.45) {
              metalCompleted = true;
              if (metalDetectedLabel == 'SCANNING') {
                metalDetectedLabel = 'ANALYZING';
              }
            }
          } else {
            progress = (progress + 0.08).clamp(0.0, 1.0);
            if (progress >= 1.0) {
              timer.cancel();
              Future.delayed(const Duration(milliseconds: 300), () {
                if (mounted && !isCancelled) {
                  Navigator.pop(context, {
                    'success': true,
                    'imagePath': widget.imagePath,
                    'scan': completedScan,
                  });
                }
              });
            }
          }
        });
      },
    );

    _callBackendScan();
  }

  Future<void> _callBackendScan() async {
    _uploadClient?.close();
    final client = http.Client();
    _uploadClient = client;
    try {
      final response = await context.read<ScanProvider>().uploadAndAnalyzeScan(
            imagePath: widget.imagePath,
            captureMode: widget.captureMode,
            zoomLevel: widget.zoomLevel,
            enhanced: widget.enhanced,
            rotation: widget.rotation,
            client: client,
          );

      if (!mounted || isCancelled) return;
      final scan = (response['scan'] as Map<String, dynamic>?) ?? {};
      final stages = (scan['stages'] as Map<String, dynamic>?) ?? {};
      final metalStage = stages['metalDetection'] as Map<String, dynamic>?;
      final gemStage = stages['gemstoneMatching'] as Map<String, dynamic>?;
      final valStage = stages['valuationRange'] as Map<String, dynamic>?;

      setState(() {
        completedScan = scan;
        activeScanId = scan['_id']?.toString();
        metalCompleted = true;
        gemstoneRunning = false;
        valuationCompleted = true;
        metalDetectedLabel =
            (metalStage?['detectedValue'] as String?) ?? 'DETECTED';
        gemstoneLabel = (gemStage?['status'] as String?) ?? 'COMPLETED';
        valuationLabel = (valStage?['status'] as String?) ?? 'COMPLETED';
      });
    } on ApiException catch (e) {
      analysisTimer?.cancel();
      if (mounted && !isCancelled) {
        setState(() => errorMessage = e.message);
      }
    } catch (e) {
      analysisTimer?.cancel();
      if (mounted && !isCancelled) {
        setState(() => errorMessage = 'Analysis failed: $e');
      }
    }
  }

  Future<void> _cancelAnalysis() async {
    analysisTimer?.cancel();
    setState(() => isCancelled = true);
    _uploadClient?.close();
    _uploadClient = null;
    if (activeScanId != null) {
      await context.read<ScanProvider>().cancelScan(activeScanId!);
    }
    if (mounted) {
      Navigator.pop(context, {'success': false, 'cancelled': true});
    }
  }

  @override
  Widget build(BuildContext context) {
    final percentage = (progress * 100).round();

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('AI Analysis'),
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
                  color: AppTheme.primarySoft,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  '$percentage%',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.primary,
                    fontWeight: FontWeight.w700,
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
              // Scan Preview Card
              Container(
                decoration: AppTheme.cardDecoration(radius: 22),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    SizedBox(
                      height: 270,
                      width: double.infinity,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          _buildAnalysisImage(),
                          AnimatedBuilder(
                            animation: scanController,
                            builder: (context, child) {
                              return Positioned(
                                top: scanController.value * 250,
                                left: 0,
                                right: 0,
                                child: Container(
                                  height: 3,
                                  decoration: BoxDecoration(
                                    color: AppTheme.accent,
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppTheme.accent
                                            .withValues(alpha: 0.7),
                                        blurRadius: 12,
                                        spreadRadius: 1,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                          Positioned(
                            bottom: 12,
                            left: 12,
                            right: 12,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 9,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.94),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  const Expanded(
                                    child: Text(
                                      'MODEL · CARAT-V4.2',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: AppTheme.ink,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    errorMessage != null
                                        ? 'Error occurred'
                                        : (percentage >= 100
                                            ? 'Analysis complete'
                                            : 'Scanning facets...'),
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: errorMessage != null
                                          ? AppTheme.danger
                                          : AppTheme.primary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(99),
                            child: LinearProgressIndicator(
                              value: progress,
                              minHeight: 8,
                              backgroundColor: const Color(0xFFEDF0F7),
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                AppTheme.primary,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          _statusRow(
                            icon: metalCompleted
                                ? Icons.check_circle_rounded
                                : Icons.radio_button_unchecked_rounded,
                            title: 'Metal & hallmark detection',
                            value: metalDetectedLabel,
                            completed: metalCompleted,
                          ),
                          const SizedBox(height: 12),
                          _statusRow(
                            icon: gemstoneRunning
                                ? Icons.sync_rounded
                                : Icons.check_circle_rounded,
                            title: 'Gemstone cut & hue matching',
                            value: gemstoneLabel,
                            completed: !gemstoneRunning,
                          ),
                          const SizedBox(height: 12),
                          _statusRow(
                            icon: valuationCompleted
                                ? Icons.check_circle_rounded
                                : Icons.radio_button_unchecked_rounded,
                            title: 'Estimated valuation range',
                            value: valuationLabel,
                            completed: valuationCompleted,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              if (errorMessage != null) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.dangerSoft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          errorMessage!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.danger,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: _startAnalysis,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              ],

              const Spacer(),

              SizedBox(
                width: double.infinity,
                height: 50,
                child: OutlinedButton(
                  onPressed: _cancelAnalysis,
                  child: const Text('Cancel Analysis'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAnalysisImage() {
    final targetPath = widget.imagePath.trim();
    if (targetPath.isEmpty) {
      return const ColoredBox(
        color: AppTheme.primarySoft,
        child: Icon(Icons.diamond_outlined, size: 65, color: AppTheme.primary),
      );
    }

    if (targetPath.startsWith('http')) {
      return Image.network(
        targetPath,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const ColoredBox(
          color: AppTheme.primarySoft,
          child: Icon(Icons.diamond_outlined, size: 65, color: AppTheme.primary),
        ),
      );
    }

    return Image.file(
      File(targetPath),
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => const ColoredBox(
        color: AppTheme.primarySoft,
        child: Icon(Icons.diamond_outlined, size: 65, color: AppTheme.primary),
      ),
    );
  }

  Widget _statusRow({
    required IconData icon,
    required String title,
    required String value,
    required bool completed,
  }) {
    return Row(
      children: [
        Icon(
          icon,
          size: 18,
          color: completed ? AppTheme.success : AppTheme.muted,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 12.5,
              color: AppTheme.ink,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: completed ? AppTheme.successSoft : AppTheme.background,
            borderRadius: BorderRadius.circular(99),
          ),
          child: Text(
            value,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: completed ? AppTheme.success : AppTheme.muted,
            ),
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    analysisTimer?.cancel();
    _uploadClient?.close();
    scanController.dispose();
    super.dispose();
  }
}
