import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_jewelix_/theme/app_theme.dart';
import 'package:image_picker/image_picker.dart';

class GalleryUploadScreen extends StatefulWidget {
  const GalleryUploadScreen({super.key});

  @override
  State<GalleryUploadScreen> createState() => _GalleryUploadScreenState();
}

class _GalleryUploadScreenState extends State<GalleryUploadScreen> {
  final ImagePicker picker = ImagePicker();
  List<XFile> selectedImages = [];
  String selectedAlbum = 'Recent Photos';

  Future<void> browseImages() async {
    try {
      final List<XFile> images = await picker.pickMultiImage(imageQuality: 90);
      if (images.isNotEmpty) {
        setState(() {
          for (final image in images) {
            if (!selectedImages.any((s) => s.path == image.path)) {
              selectedImages.add(image);
            }
          }
        });
      }
    } catch (e) {
      debugPrint('Image selection error: $e');
    }
  }

  void toggleImage(XFile image) {
    setState(() {
      if (selectedImages.any((item) => item.path == image.path)) {
        selectedImages.removeWhere((item) => item.path == image.path);
      } else {
        selectedImages.add(image);
      }
    });
  }

  bool isSelected(XFile image) =>
      selectedImages.any((item) => item.path == image.path);

  void continueToPreview() {
    if (selectedImages.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one photo')),
      );
      return;
    }
    Navigator.pop(context, selectedImages.map((e) => e.path).toList());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Select Photos'),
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
                  '${selectedImages.length} selected',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppTheme.primary,
                    fontWeight: FontWeight.w600,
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
              Row(
                children: [
                  PopupMenuButton<String>(
                    onSelected: (v) => setState(() => selectedAlbum = v),
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'Recent Photos',
                        child: Text('Recent Photos'),
                      ),
                      PopupMenuItem(
                        value: 'All Photos',
                        child: Text('All Photos'),
                      ),
                    ],
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: AppTheme.cardDecoration(radius: 10),
                      child: Row(
                        children: [
                          Text(
                            selectedAlbum,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(Icons.keyboard_arrow_down, size: 18),
                        ],
                      ),
                    ),
                  ),
                  const Spacer(),
                  const Text(
                    'JPG · PNG · HEIC',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: AppTheme.muted,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Expanded(
                child: selectedImages.isEmpty
                    ? Center(
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(32),
                          decoration: AppTheme.cardDecoration(radius: 20),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                height: 64,
                                width: 64,
                                decoration: BoxDecoration(
                                  color: AppTheme.primarySoft,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: const Icon(
                                  Icons.photo_library_outlined,
                                  size: 32,
                                  color: AppTheme.primary,
                                ),
                              ),
                              const SizedBox(height: 14),
                              const Text(
                                'No photos selected',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.ink,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Browse your device to select jewellery images.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : GridView.builder(
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                        ),
                        itemCount: selectedImages.length,
                        itemBuilder: (context, index) {
                          final image = selectedImages[index];
                          final selected = isSelected(image);
                          return GestureDetector(
                            onTap: () => toggleImage(image),
                            child: Stack(
                              children: [
                                Positioned.fill(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(16),
                                    child: Image.file(
                                      File(image.path),
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                                if (selected)
                                  Positioned.fill(
                                    child: Container(
                                      decoration: BoxDecoration(
                                        border: Border.all(
                                          color: AppTheme.primary,
                                          width: 2.5,
                                        ),
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                    ),
                                  ),
                                Positioned(
                                  top: 8,
                                  right: 8,
                                  child: Container(
                                    height: 24,
                                    width: 24,
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? AppTheme.primary
                                          : Colors.black38,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 1.5,
                                      ),
                                    ),
                                    child: selected
                                        ? const Icon(
                                            Icons.check,
                                            color: Colors.white,
                                            size: 14,
                                          )
                                        : null,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: browseImages,
                  icon: const Icon(
                    Icons.add_photo_alternate_outlined,
                    size: 19,
                    color: AppTheme.primary,
                  ),
                  label: const Text(
                    'Browse device files',
                    style: TextStyle(color: AppTheme.primary),
                  ),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppTheme.primarySoft,
                    side: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: continueToPreview,
                  child: const Text('Continue to Preview'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
