import 'package:flutter/material.dart';
import 'package:flutter_jewelix_/ai%20processing%20screen/ai_processing_screen.dart';
import 'package:flutter_jewelix_/camera%20capture%20screen/camera_capture_screen.dart';
import 'package:flutter_jewelix_/gallery%20_screen/gallery_screen.dart';
import 'package:flutter_jewelix_/identification%20screen/identification_scree.dart';
import 'package:flutter_jewelix_/image%20screen/image_preview_screen.dart';

/// Orchestrates the multi-step jewellery capture, preview, AI processing
/// (connected to `jwelx_backend`), and identification result navigation flow.
class ScanFlow {
  ScanFlow._();

  static const String sampleJewelleryUrl =
      'https://images.unsplash.com/photo-1605100804763-247f67b3557e';

  /// Launches the camera capture flow and chains into preview, AI processing,
  /// and identification result. Loops back to camera if the user taps Retake.
  static Future<void> startCameraScan(
    BuildContext context, {
    String? stockItemId,
  }) async {
    await _startCameraWithNavigator(
      Navigator.of(context),
      stockItemId: stockItemId,
    );
  }

  /// Launches the gallery picker flow and chains into preview, AI processing,
  /// and identification result.
  static Future<void> startGalleryUpload(
    BuildContext context, {
    String? stockItemId,
  }) async {
    final navigator = Navigator.of(context);
    final selectedPaths = await navigator.push<List<String>>(
      MaterialPageRoute(
        builder: (_) => const GalleryUploadScreen(),
      ),
    );

    if (selectedPaths == null || selectedPaths.isEmpty || !navigator.mounted) {
      return;
    }

    for (final path in selectedPaths) {
      if (!navigator.mounted) return;
      final outcome = await _runPreviewAndIdentify(
        navigator,
        imagePath: path,
        captureMode: 'Gallery',
        stockItemId: stockItemId,
      );
      if (outcome == 'retake' || outcome == 'scan_another') {
        if (navigator.mounted) {
          await _startCameraWithNavigator(navigator, stockItemId: stockItemId);
        }
        return;
      }
      if (outcome == 'cancelled') {
        return;
      }
    }
  }

  /// Starts the identification flow directly from an existing image path or URL.
  static Future<void> startFromImage(
    BuildContext context,
    String imagePath, {
    String captureMode = 'Full Piece',
    String? stockItemId,
  }) async {
    final navigator = Navigator.of(context);
    final outcome = await _runPreviewAndIdentify(
      navigator,
      imagePath: imagePath,
      captureMode: captureMode,
      stockItemId: stockItemId,
    );
    if ((outcome == 'retake' || outcome == 'scan_another') &&
        navigator.mounted) {
      await _startCameraWithNavigator(navigator, stockItemId: stockItemId);
    }
  }

  static Future<void> _startCameraWithNavigator(
    NavigatorState navigator, {
    String? stockItemId,
  }) async {
    while (navigator.mounted) {
      final captureResult = await navigator.push<dynamic>(
        MaterialPageRoute(
          builder: (_) => const CameraCaptureScreen(),
        ),
      );

      if (captureResult == null || !navigator.mounted) return;

      String capturedPath;
      String captureMode = 'Full Piece';
      double zoomLevel = 2.0;

      if (captureResult is Map<String, dynamic>) {
        capturedPath = (captureResult['imagePath'] as String?) ?? '';
        captureMode = (captureResult['captureMode'] as String?) ?? 'Full Piece';
        zoomLevel = (captureResult['zoomLevel'] as num?)?.toDouble() ?? 2.0;
      } else if (captureResult is String) {
        capturedPath = captureResult;
      } else {
        return;
      }

      if (capturedPath.isEmpty) return;

      final outcome = await _runPreviewAndIdentify(
        navigator,
        imagePath: capturedPath,
        captureMode: captureMode,
        zoomLevel: zoomLevel,
        stockItemId: stockItemId,
      );
      if (outcome != 'retake' && outcome != 'scan_another') return;
    }
  }

  static Future<String> _runPreviewAndIdentify(
    NavigatorState navigator, {
    required String imagePath,
    String captureMode = 'Full Piece',
    double zoomLevel = 2.0,
    String? stockItemId,
  }) async {
    final previewResult = await navigator.push<dynamic>(
      MaterialPageRoute(
        builder: (_) => ImagePreviewScreen(imagePath: imagePath),
      ),
    );

    if (previewResult == null || !navigator.mounted) {
      return 'cancelled';
    }

    String finalImagePath = imagePath;
    bool enhanced = false;
    int rotation = 0;

    if (previewResult == 'retake') {
      return 'retake';
    } else if (previewResult is Map<String, dynamic>) {
      if (previewResult['action'] == 'retake') {
        return 'retake';
      }
      finalImagePath = (previewResult['imagePath'] as String?) ?? imagePath;
      enhanced = (previewResult['enhanced'] as bool?) ?? false;
      rotation = (previewResult['rotation'] as int?) ?? 0;
    } else if (previewResult is String) {
      finalImagePath = previewResult;
    }

    final aiResult = await navigator.push<Map<String, dynamic>>(
      MaterialPageRoute(
        builder: (_) => AIProcessingScreen(
          imagePath: finalImagePath,
          captureMode: captureMode,
          zoomLevel: zoomLevel,
          enhanced: enhanced,
          rotation: rotation,
        ),
      ),
    );

    if (aiResult == null || aiResult['success'] != true || !navigator.mounted) {
      return 'cancelled';
    }

    final resultAction = await navigator.push<String>(
      MaterialPageRoute(
        builder: (_) => IdentificationResultScreen(
          imagePath: (aiResult['imagePath'] as String?) ?? finalImagePath,
          scanData: aiResult['scan'] as Map<String, dynamic>?,
          stockItemId: stockItemId,
        ),
      ),
    );
    return resultAction ?? 'done';
  }
}
