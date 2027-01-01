import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:flutter_jewelix_/theme/app_theme.dart';
import 'package:image_picker/image_picker.dart';

class CameraCaptureScreen extends StatefulWidget {
  const CameraCaptureScreen({super.key});

  @override
  State<CameraCaptureScreen> createState() => _CameraCaptureScreenState();
}

class _CameraCaptureScreenState extends State<CameraCaptureScreen> {
  CameraController? cameraController;
  final ImagePicker picker = ImagePicker();

  bool isCameraReady = false;
  bool flashEnabled = false;
  int selectedMode = 0;
  double zoomLevel = 2.0;

  final List<String> captureModes = ['Full Piece', 'Hallmark', 'Gemstone'];

  @override
  void initState() {
    super.initState();
    initializeCamera();
  }

  Future<void> initializeCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) return;

      cameraController = CameraController(
        cameras.first,
        ResolutionPreset.high,
        enableAudio: false,
      );

      await cameraController!.initialize();
      await cameraController!.setZoomLevel(zoomLevel);

      if (mounted) {
        setState(() => isCameraReady = true);
      }
    } catch (e) {
      debugPrint('Camera Error: $e');
    }
  }

  Future<void> captureImage() async {
    if (cameraController == null ||
        !cameraController!.value.isInitialized ||
        cameraController!.value.isTakingPicture) {
      return;
    }

    try {
      final XFile image = await cameraController!.takePicture();
      if (!mounted) return;
      Navigator.pop(context, {
        'imagePath': image.path,
        'captureMode': captureModes[selectedMode],
        'zoomLevel': zoomLevel,
      });
    } catch (e) {
      debugPrint('Capture Error: $e');
    }
  }

  Future<void> toggleFlash() async {
    if (cameraController == null) return;
    try {
      flashEnabled = !flashEnabled;
      await cameraController!.setFlashMode(
        flashEnabled ? FlashMode.torch : FlashMode.off,
      );
      setState(() {});
    } catch (e) {
      debugPrint('Flash Error: $e');
    }
  }

  Future<void> toggleZoom() async {
    if (cameraController == null) return;
    zoomLevel = zoomLevel == 2.0 ? 1.0 : 2.0;
    await cameraController!.setZoomLevel(zoomLevel);
    setState(() {});
  }

  Future<void> selectFromGallery() async {
    try {
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 90,
      );
      if (image != null && mounted) {
        Navigator.pop(context, {
          'imagePath': image.path,
          'captureMode': 'Gallery',
          'zoomLevel': zoomLevel,
        });
      }
    } catch (e) {
      debugPrint('Gallery Error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0F1D),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            children: [
              // Top bar
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _circleBtn(Icons.close_rounded, () => Navigator.pop(context)),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(
                        color: AppTheme.accent.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Text(
                      'MACRO LOUPE · ${zoomLevel.toStringAsFixed(1)}X',
                      style: const TextStyle(
                        color: AppTheme.accent,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  _circleBtn(
                    flashEnabled ? Icons.flash_on_rounded : Icons.flash_off_rounded,
                    toggleFlash,
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Viewfinder
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (isCameraReady && cameraController != null)
                        CameraPreview(cameraController!)
                      else
                        Container(
                          color: const Color(0xFF141B2D),
                          child: const Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CircularProgressIndicator(
                                  color: AppTheme.accent,
                                  strokeWidth: 2,
                                ),
                                SizedBox(height: 12),
                                Text(
                                  'Initializing macro camera...',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      Positioned(
                        top: 24,
                        left: 24,
                        right: 24,
                        bottom: 24,
                        child: IgnorePointer(
                          child: CustomPaint(painter: _FramePainter()),
                        ),
                      ),
                      Positioned(
                        bottom: 16,
                        left: 0,
                        right: 0,
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.65),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: const Text(
                              'Center piece & hallmark inside frame',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 11.5,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Mode Selector
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Row(
                  children: List.generate(captureModes.length, (index) {
                    final selected = selectedMode == index;
                    return Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => selectedMode = index),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          decoration: BoxDecoration(
                            color:
                                selected ? AppTheme.accent : Colors.transparent,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Center(
                            child: Text(
                              captureModes[index],
                              style: TextStyle(
                                fontSize: 12,
                                color: selected
                                    ? const Color(0xFF0A1D4A)
                                    : Colors.white70,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),

              const SizedBox(height: 18),

              // Shutter Controls
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _bottomTool(
                    Icons.photo_library_rounded,
                    'Gallery',
                    selectFromGallery,
                  ),
                  GestureDetector(
                    onTap: isCameraReady ? captureImage : null,
                    child: Container(
                      height: 74,
                      width: 74,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: AppTheme.accent, width: 3.5),
                      ),
                      child: Center(
                        child: Container(
                          height: 58,
                          width: 58,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ),
                  ),
                  _bottomTool(
                    Icons.zoom_in_rounded,
                    '${zoomLevel.toStringAsFixed(1)}x',
                    toggleZoom,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _circleBtn(IconData icon, VoidCallback onTap) {
    return InkWell(
      borderRadius: BorderRadius.circular(99),
      onTap: onTap,
      child: Container(
        height: 42,
        width: 42,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.1),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: Colors.white, size: 20),
      ),
    );
  }

  Widget _bottomTool(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            height: 46,
            width: 46,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: Colors.white, size: 22),
          ),
          const SizedBox(height: 5),
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 11.5),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    cameraController?.dispose();
    super.dispose();
  }
}

class _FramePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppTheme.accent
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    const double l = 26;
    canvas.drawLine(const Offset(0, l), Offset.zero, paint);
    canvas.drawLine(Offset.zero, const Offset(l, 0), paint);
    canvas.drawLine(Offset(size.width - l, 0), Offset(size.width, 0), paint);
    canvas.drawLine(Offset(size.width, 0), Offset(size.width, l), paint);
    canvas.drawLine(Offset(0, size.height - l), Offset(0, size.height), paint);
    canvas.drawLine(Offset(0, size.height), Offset(l, size.height), paint);
    canvas.drawLine(
      Offset(size.width - l, size.height),
      Offset(size.width, size.height),
      paint,
    );
    canvas.drawLine(
      Offset(size.width, size.height - l),
      Offset(size.width, size.height),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
