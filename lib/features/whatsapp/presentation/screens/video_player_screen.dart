import 'package:chewie/chewie.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../../../core/theme/app_colors.dart';
import '../media_saver.dart';

/// In-app video player (play/pause/seek/fullscreen) with a Save-to-gallery action.
class VideoPlayerScreen extends StatefulWidget {
  const VideoPlayerScreen({super.key, required this.url, this.caption});

  final String url;
  final String? caption;

  static Future<void> open(BuildContext context, String url, {String? caption}) {
    return Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => VideoPlayerScreen(url: url, caption: caption)),
    );
  }

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  VideoPlayerController? _video;
  ChewieController? _chewie;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      final v = VideoPlayerController.networkUrl(Uri.parse(widget.url));
      await v.initialize();
      _chewie = ChewieController(
        videoPlayerController: v,
        autoPlay: true,
        looping: false,
        aspectRatio: v.value.aspectRatio == 0 ? 16 / 9 : v.value.aspectRatio,
        materialProgressColors: ChewieProgressColors(playedColor: AppColors.whatsapp),
      );
      if (mounted) setState(() => _video = v);
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    }
  }

  @override
  void dispose() {
    _chewie?.dispose();
    _video?.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await MediaSaver.saveToGallery(widget.url, isVideo: true);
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
      body: Center(
        child: _error != null
            ? Text('Could not play video.\n$_error',
                textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70))
            : _chewie != null && _video != null
                ? Chewie(controller: _chewie!)
                : const CircularProgressIndicator(color: Colors.white),
      ),
    );
  }
}
