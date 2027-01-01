import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_jewelix_/theme/app_theme.dart';
import 'package:image_cropper/image_cropper.dart';

class ImagePreviewScreen extends StatefulWidget {
  final String? imagePath;

  const ImagePreviewScreen({
    super.key,
    this.imagePath,
  });

  @override
  State<ImagePreviewScreen> createState() => _ImagePreviewScreenState();
}

class _ImagePreviewScreenState extends State<ImagePreviewScreen> {
  int rotation = 0;
  bool enhanced = false;
  bool isCropping = false;
  String currentImageUrl = '';

  @override
  void initState() {
    super.initState();
    currentImageUrl = widget.imagePath ?? '';
  }

  void rotateImage() => setState(() => rotation = (rotation + 1) % 4);
  void enhanceImage() => setState(() => enhanced = !enhanced);

  Future<void> cropImage() async {
    if (isCropping || currentImageUrl.isEmpty) return;
    setState(() => isCropping = true);
    try {
      final cropped = await ImageCropper().cropImage(
        sourcePath: currentImageUrl,
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Crop Image',
            toolbarColor: AppTheme.primary,
            toolbarWidgetColor: Colors.white,
          ),
          IOSUiSettings(title: 'Crop Image'),
        ],
      );
      if (cropped != null && mounted) {
        setState(() {
          currentImageUrl = cropped.path;
          rotation = 0;
        });
      }
    } catch (e) {
      debugPrint('Crop error: $e');
    } finally {
      if (mounted) setState(() => isCropping = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Image Preview'),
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
                child: const Text(
                  'STEP 2 OF 3',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primary,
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
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: AppTheme.cardDecoration(radius: 20),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ColorFiltered(
                        colorFilter: enhanced
                            ? const ColorFilter.matrix([
                                1.15, 0, 0, 0, 5,
                                0, 1.15, 0, 0, 5,
                                0, 0, 1.15, 0, 5,
                                0, 0, 0, 1, 0,
                              ])
                            : const ColorFilter.mode(
                                Colors.transparent,
                                BlendMode.dst,
                              ),
                        child: RotatedBox(
                          quarterTurns: rotation,
                          child: currentImageUrl.isEmpty
                              ? const Center(
                                  child: Icon(
                                    Icons.diamond_outlined,
                                    size: 58,
                                    color: AppTheme.muted,
                                  ),
                                )
                              : currentImageUrl.startsWith('http')
                                  ? Image.network(
                                      currentImageUrl,
                                      fit: BoxFit.contain,
                                      errorBuilder: (_, _, _) => const Center(
                                        child: Icon(
                                          Icons.broken_image_outlined,
                                          size: 46,
                                          color: AppTheme.muted,
                                        ),
                                      ),
                                    )
                                  : Image.file(
                                      File(currentImageUrl),
                                      fit: BoxFit.contain,
                                      errorBuilder: (_, _, _) => const Center(
                                        child: Icon(
                                          Icons.broken_image_outlined,
                                          size: 46,
                                          color: AppTheme.muted,
                                        ),
                                      ),
                                    ),
                        ),
                      ),
                      Positioned(
                        bottom: 12,
                        left: 12,
                        right: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.94),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppTheme.border),
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.check_circle_rounded,
                                size: 16,
                                color: AppTheme.success,
                              ),
                              SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'Sharp focus · Lighting optimal',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              Text(
                                'HD',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _editBtn(Icons.crop_rounded, 'Crop', cropImage),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _editBtn(
                      Icons.rotate_right_rounded,
                      'Rotate',
                      rotateImage,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _editBtn(
                      Icons.tune_rounded,
                      enhanced ? 'Original' : 'Enhance',
                      enhanceImage,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 50,
                      child: OutlinedButton(
                        onPressed: () =>
                            Navigator.pop(context, {'action': 'retake'}),
                        child: const Text('Retake'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SizedBox(
                      height: 50,
                      child: ElevatedButton(
                        onPressed: isCropping
                            ? null
                            : () => Navigator.pop(context, {
                                  'action': 'identify',
                                  'imagePath': currentImageUrl,
                                  'enhanced': enhanced,
                                  'rotation': rotation,
                                }),
                        child: const Text('Identify Piece'),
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

  Widget _editBtn(IconData icon, String label, VoidCallback onTap) {
    return SizedBox(
      height: 44,
      child: OutlinedButton.icon(
        onPressed: isCropping ? null : onTap,
        icon: Icon(icon, size: 17, color: AppTheme.primary),
        label: Text(
          label,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
        style: OutlinedButton.styleFrom(
          backgroundColor: AppTheme.surface,
          padding: EdgeInsets.zero,
        ),
      ),
    );
  }
}
