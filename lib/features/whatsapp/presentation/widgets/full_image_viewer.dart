import 'package:flutter/material.dart';
import 'package:photo_view/photo_view.dart';

import '../../../../core/theme/app_colors.dart';
import '../media_saver.dart';

/// Full-screen, pinch-to-zoom image viewer with a caption overlay and a
/// Save-to-gallery action.
class FullImageViewer extends StatefulWidget {
  const FullImageViewer({super.key, required this.imageUrl, this.caption});

  final String imageUrl;
  final String? caption;

  static Future<void> open(BuildContext context, String imageUrl, {String? caption}) {
    return Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => FullImageViewer(imageUrl: imageUrl, caption: caption)),
    );
  }

  @override
  State<FullImageViewer> createState() => _FullImageViewerState();
}

class _FullImageViewerState extends State<FullImageViewer> {
  bool _saving = false;

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await MediaSaver.saveToGallery(widget.imageUrl, isVideo: false);
      if (mounted) _snack('Saved to gallery', AppColors.success);
    } catch (e) {
      if (mounted) _snack('Save failed: $e', AppColors.error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _snack(String m, Color c) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m), backgroundColor: c));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: _saving ? null : _save,
            icon: _saving
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.download_rounded),
            tooltip: 'Save to gallery',
          ),
        ],
      ),
      body: Stack(
        children: [
          PhotoView(
            imageProvider: NetworkImage(widget.imageUrl),
            backgroundDecoration: const BoxDecoration(color: Colors.black),
            minScale: PhotoViewComputedScale.contained,
            maxScale: PhotoViewComputedScale.covered * 3,
            loadingBuilder: (_, _) =>
                const Center(child: CircularProgressIndicator(color: Colors.white)),
            errorBuilder: (_, _, _) => const Center(
              child: Icon(Icons.broken_image_outlined, color: Colors.white54, size: 48),
            ),
          ),
          if ((widget.caption ?? '').isNotEmpty)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.all(16),
                color: Colors.black.withValues(alpha: 0.5),
                child: Text(widget.caption!, style: const TextStyle(color: Colors.white, fontSize: 15)),
              ),
            ),
        ],
      ),
    );
  }
}
