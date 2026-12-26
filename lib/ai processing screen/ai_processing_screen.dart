import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_jewelix_/services/api_service.dart';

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

  String metalDetectedLabel = "SCANNING";
  String gemstoneLabel = "RUNNING";
  String valuationLabel = "QUEUED";

  String? errorMessage;
  Map<String, dynamic>? completedScan;
  String? activeScanId;
  http.Client? _uploadClient;

  final Color primaryBlue = const Color(0xFF003FAD);

  final String fallbackImage =
      "https://images.unsplash.com/photo-1611652022419-a9419f74343d";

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
      metalDetectedLabel = "SCANNING";
      gemstoneLabel = "RUNNING";
      valuationLabel = "QUEUED";
    });

    // Smoothly animate progress while the real backend call completes.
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
            if (progress < 0.85) {
              progress += 0.03;
            }
            if (progress >= 0.45) {
              metalCompleted = true;
              if (metalDetectedLabel == "SCANNING") {
                metalDetectedLabel = "ANALYZING";
              }
            }
          } else {
            progress = (progress + 0.08).clamp(0.0, 1.0);
            if (progress >= 1.0) {
              timer.cancel();
              Future.delayed(const Duration(milliseconds: 350), () {
                if (mounted && !isCancelled) {
                  Navigator.pop(context, {
                    "success": true,
                    "imagePath": widget.imagePath,
                    "scan": completedScan,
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
      final response = await ApiService.instance.uploadAndAnalyzeScan(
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
            (metalStage?['detectedValue'] as String?) ?? "18K AU";
        gemstoneLabel = (gemStage?['status'] as String?) ?? "COMPLETED";
        valuationLabel = (valStage?['status'] as String?) ?? "COMPLETED";
      });
    } on ApiException catch (e) {
      analysisTimer?.cancel();
      if (mounted && !isCancelled) {
        setState(() => errorMessage = e.message);
      }
    } catch (e) {
      analysisTimer?.cancel();
      if (mounted && !isCancelled) {
        setState(() => errorMessage = "Analysis failed: $e");
      }
    }
  }

  Future<void> _cancelAnalysis() async {
    analysisTimer?.cancel();
    setState(() => isCancelled = true);
    _uploadClient?.close();
    _uploadClient = null;

    if (activeScanId != null) {
      try {
        await ApiService.instance.cancelScan(activeScanId!);
      } catch (_) {}
    }

    if (mounted) {
      Navigator.pop(context, {
        "success": false,
        "cancelled": true,
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final percentage = (progress * 100).round();

    return Scaffold(
      backgroundColor: const Color(0xFF191A20),
      appBar: AppBar(
        backgroundColor: const Color(0xFF191A20),
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          "AI Identification Processing",
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: Container(
          margin: const EdgeInsets.fromLTRB(17, 2, 17, 5),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFF9F8FD),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFF7770E8), width: 2),
          ),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: const Color(0xFFB7B2ED),
                    style: BorderStyle.solid,
                  ),
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 8,
                      ),
                      color: Colors.white,
                      child: Row(
                        children: [
                          Container(
                            height: 28,
                            width: 28,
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
                          const SizedBox(width: 7),
                          const Expanded(
                            child: Text(
                              "Analyzing Piece",
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF0F1FA),
                              border: Border.all(color: Colors.grey.shade300),
                              borderRadius: BorderRadius.circular(3),
                            ),
                            child: Text(
                              "$percentage%",
                              style: const TextStyle(
                                fontSize: 9,
                                color: Color(0xFF003FAD),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    SizedBox(
                      height: 260,
                      width: double.infinity,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          _buildAnalysisImage(),
                          AnimatedBuilder(
                            animation: scanController,
                            builder: (context, child) {
                              return Positioned(
                                top: scanController.value * 230,
                                left: 0,
                                right: 0,
                                child: Container(
                                  height: 1.5,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF244EB7),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.blue
                                            .withValues(alpha: 0.5),
                                        blurRadius: 5,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                          Positioned(
                            bottom: 9,
                            left: 8,
                            right: 8,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 9,
                              ),
                              color: Colors.white.withValues(alpha: 0.95),
                              child: Row(
                                children: [
                                  const Expanded(
                                    child: Text(
                                      "MODEL · CARAT-V4.2",
                                      style: TextStyle(
                                        fontSize: 8,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    errorMessage != null
                                        ? "Error occurred"
                                        : (percentage >= 100
                                            ? "Analysis complete"
                                            : "Scanning facets..."),
                                    style: TextStyle(
                                      fontSize: 8,
                                      color: errorMessage != null
                                          ? const Color(0xFFB91C1C)
                                          : const Color(0xFF003FAD),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 10),

                    Container(
                      padding: const EdgeInsets.all(10),
                      color: Colors.white,
                      child: Column(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: LinearProgressIndicator(
                              value: progress,
                              minHeight: 6,
                              backgroundColor: const Color(0xFFE9E8F0),
                              valueColor: AlwaysStoppedAnimation<Color>(
                                primaryBlue,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          statusRow(
                            icon: metalCompleted
                                ? Icons.check_circle_outline
                                : Icons.circle_outlined,
                            title: "Metal & hallmark detection",
                            value: metalDetectedLabel,
                            completed: metalCompleted,
                          ),
                          const SizedBox(height: 9),
                          statusRow(
                            icon: gemstoneRunning
                                ? Icons.sync
                                : Icons.check_circle_outline,
                            title: "Gemstone cut & hue matching",
                            value: gemstoneLabel,
                            completed: !gemstoneRunning,
                          ),
                          const SizedBox(height: 9),
                          statusRow(
                            icon: valuationCompleted
                                ? Icons.check_circle_outline
                                : Icons.circle_outlined,
                            title: "Estimated valuation range",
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
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFCE3E3),
                    borderRadius: BorderRadius.circular(5),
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
                        onPressed: _startAnalysis,
                        child: const Text(
                          "Retry",
                          style: TextStyle(fontSize: 10),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const Spacer(),

              SizedBox(
                width: double.infinity,
                height: 42,
                child: OutlinedButton(
                  onPressed: _cancelAnalysis,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.black87,
                    backgroundColor: Colors.white,
                    side: BorderSide(color: Colors.grey.shade400),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  child: const Text(
                    "Cancel Analysis",
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAnalysisImage() {
    final targetPath =
        widget.imagePath.isNotEmpty ? widget.imagePath : fallbackImage;

    if (targetPath.startsWith('http')) {
      return Image.network(
        targetPath,
        fit: BoxFit.cover,
        width: double.infinity,
        height: 260,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return const Center(child: CircularProgressIndicator());
        },
        errorBuilder: (_, _, _) => const ColoredBox(
          color: Color(0xFFDCE2E5),
          child: Icon(Icons.diamond, size: 65, color: Colors.grey),
        ),
      );
    }

    return Image.file(
      File(targetPath),
      fit: BoxFit.cover,
      width: double.infinity,
      height: 260,
      errorBuilder: (_, _, _) => const ColoredBox(
        color: Color(0xFFDCE2E5),
        child: Icon(Icons.diamond, size: 65, color: Colors.grey),
      ),
    );
  }

  Widget statusRow({
    required IconData icon,
    required String title,
    required String value,
    required bool completed,
  }) {
    return Row(
      children: [
        Icon(
          icon,
          size: 13,
          color: completed ? const Color(0xFF003FAD) : Colors.black54,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(fontSize: 9, color: Colors.black87),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 8,
            color: completed ? const Color(0xFF234E8D) : Colors.black54,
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
