import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../../../../core/theme/app_colors.dart';
import '../image_stamp.dart';
import '../providers/wa_providers.dart';
import '../screens/caption_editor_screen.dart';

/// The bottom message composer: attach (＋) + text field + send.
/// When the 24-hour window is closed, free-form input is disabled and a
/// "send a template" prompt is shown instead.
class ChatComposer extends ConsumerStatefulWidget {
  const ChatComposer({
    super.key,
    required this.conversationId,
    required this.canSendFreeform,
    required this.recipientLabel,
    required this.onSendTemplate,
  });

  final int conversationId;
  final bool canSendFreeform;
  final String recipientLabel;
  final VoidCallback onSendTemplate;

  @override
  ConsumerState<ChatComposer> createState() => _ChatComposerState();
}

class _ChatComposerState extends ConsumerState<ChatComposer> {
  final _controller = TextEditingController();
  final _picker = ImagePicker();
  final _recorder = AudioRecorder();
  bool _hasText = false;

  // Voice recording state
  bool _recording = false;
  int _recordSecs = 0;
  Timer? _recordTimer;
  String? _recordPath;

  ChatNotifier get _notifier => ref.read(chatProvider(widget.conversationId).notifier);

  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      final has = _controller.text.trim().isNotEmpty;
      if (has != _hasText) setState(() => _hasText = has);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _recordTimer?.cancel();
    _recorder.dispose();
    super.dispose();
  }

  Future<void> _sendText() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    _controller.clear();
    try {
      await _notifier.sendText(text);
    } catch (e) {
      if (mounted) _error(e);
    }
  }

  void _error(Object e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$e'), backgroundColor: AppColors.error),
    );
  }

  Future<void> _openAttachSheet() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _AttachOption(icon: Icons.photo_camera_rounded, label: 'Camera', color: AppColors.accentMagenta, onTap: () => Navigator.pop(context, 'camera')),
              _AttachOption(icon: Icons.photo_library_rounded, label: 'Gallery', color: AppColors.secondary, onTap: () => Navigator.pop(context, 'gallery')),
              _AttachOption(icon: Icons.videocam_rounded, label: 'Video', color: AppColors.accentOrange, onTap: () => Navigator.pop(context, 'video')),
              _AttachOption(icon: Icons.insert_drive_file_rounded, label: 'Document', color: AppColors.accentBlue, onTap: () => Navigator.pop(context, 'document')),
            ],
          ),
        ),
      ),
    );
    if (choice == null || !mounted) return;
    switch (choice) {
      case 'camera':
        await _pickImage(ImageSource.camera);
      case 'gallery':
        await _pickImagesFromGallery();
      case 'video':
        await _pickVideo();
      case 'document':
        await _pickDocument();
    }
  }

  Future<void> _pickVideo() async {
    final XFile? file = await _picker.pickVideo(source: ImageSource.gallery);
    if (file == null || !mounted) return;
    try {
      await _notifier.sendVideo(file.path);
    } catch (e) {
      if (mounted) _error(e);
    }
  }

  /* ----- Voice recording ----- */

  Future<void> _startRecording() async {
    if (!await _recorder.hasPermission()) {
      if (mounted) _error('Microphone permission denied');
      return;
    }
    final dir = await getTemporaryDirectory();
    final path = '${dir.path}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
    await _recorder.start(const RecordConfig(encoder: AudioEncoder.aacLc), path: path);
    _recordPath = path;
    _recordSecs = 0;
    setState(() => _recording = true);
    _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _recordSecs++);
    });
  }

  Future<void> _cancelRecording() async {
    _recordTimer?.cancel();
    try {
      await _recorder.stop();
    } catch (_) {}
    if (_recordPath != null) {
      try {
        await File(_recordPath!).delete();
      } catch (_) {}
    }
    _recordPath = null;
    if (mounted) setState(() => _recording = false);
  }

  Future<void> _stopAndSend() async {
    _recordTimer?.cancel();
    String? path;
    try {
      path = await _recorder.stop();
    } catch (_) {}
    path ??= _recordPath;
    if (mounted) setState(() => _recording = false);
    if (path == null) return;
    try {
      await _notifier.sendAudio(path, filename: 'voice.m4a');
    } catch (e) {
      if (mounted) _error(e);
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    // Downscale at capture — a full-res camera photo is huge, which makes
    // caption-stamping, JPEG encoding and upload all slow. 1600px is plenty for
    // WhatsApp (it re-compresses anyway).
    final XFile? file = await _picker.pickImage(
      source: source,
      imageQuality: 85,
      maxWidth: 1600,
      maxHeight: 1600,
    );
    if (file == null || !mounted) return;
    await _openCaptionEditor([file]);
  }

  /// Gallery picks allow several photos at once; they're captioned individually
  /// in the editor and then sent one after another.
  Future<void> _pickImagesFromGallery() async {
    final List<XFile> files = await _picker.pickMultiImage(
      imageQuality: 85,
      maxWidth: 1600,
      maxHeight: 1600,
    );
    if (files.isEmpty || !mounted) return;
    await _openCaptionEditor(files);
  }

  /// Don't send straight away — let the user type a caption per photo first.
  /// Whatever they type is burned onto that image (bottom-right) before upload.
  Future<void> _openCaptionEditor(List<XFile> files) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CaptionEditorScreen.multiple(
          images: [for (final f in files) FileImage(File(f.path))],
          recipientLabel: widget.recipientLabel,
          onSendAll: (entries) async {
            for (final e in entries) {
              final stamped =
                  await ImageStamp.stampBottomRight(File(files[e.index].path), e.caption);
              // The caption is now part of the image, so send with no WA caption.
              await _notifier.sendImage(stamped.path, caption: '');
            }
          },
        ),
      ),
    );
  }

  Future<void> _pickDocument() async {
    final result = await FilePicker.platform.pickFiles(withData: false);
    final path = result?.files.single.path;
    if (path == null || !mounted) return;
    try {
      await _notifier.sendDocument(path, filename: result!.files.single.name);
    } catch (e) {
      if (mounted) _error(e);
    }
  }

  String get _recordLabel {
    final m = (_recordSecs ~/ 60).toString().padLeft(2, '0');
    final s = (_recordSecs % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.canSendFreeform) {
      return _WindowClosedBar(onSendTemplate: widget.onSendTemplate);
    }
    if (_recording) {
      return SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
          child: Row(
            children: [
              IconButton(
                onPressed: _cancelRecording,
                icon: const Icon(Icons.delete_rounded, color: AppColors.error),
                tooltip: 'Cancel',
              ),
              const SizedBox(width: 4),
              const _RecDot(),
              const SizedBox(width: 10),
              Text(_recordLabel, style: const TextStyle(fontSize: 16, color: AppColors.textPrimary)),
              const Spacer(),
              const Text('Recording…', style: TextStyle(color: AppColors.textSecondary)),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: _stopAndSend,
                child: Container(
                  width: 50,
                  height: 50,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(colors: [AppColors.whatsapp, Color(0xFF128C7E)]),
                  ),
                  child: const Icon(Icons.send_rounded, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      );
    }
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            // Rounded input pill: attach • text • camera
            Expanded(
              child: Container(
                constraints: const BoxConstraints(minHeight: 50),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.07),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    IconButton(
                      onPressed: _openAttachSheet,
                      icon: const Icon(Icons.attach_file_rounded, color: AppColors.textSecondary, size: 22),
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Attach',
                    ),
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        minLines: 1,
                        maxLines: 5,
                        textCapitalization: TextCapitalization.sentences,
                        style: const TextStyle(fontSize: 16),
                        decoration: const InputDecoration(
                          hintText: 'Message',
                          isCollapsed: true,
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => _pickImage(ImageSource.camera),
                      icon: const Icon(Icons.photo_camera_rounded, color: AppColors.textSecondary, size: 22),
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Camera',
                    ),
                    const SizedBox(width: 2),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 7),
            // Send (arrow when typing) / attach (+) when empty
            Container(
              width: 50,
              height: 50,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF2BE376), AppColors.whatsapp, Color(0xFF128C7E)],
                ),
                boxShadow: [
                  BoxShadow(color: Color(0x3325D366), blurRadius: 10, offset: Offset(0, 4)),
                ],
              ),
              child: IconButton(
                onPressed: _hasText ? _sendText : _startRecording,
                icon: Icon(_hasText ? Icons.send_rounded : Icons.mic_rounded, color: Colors.white),
                tooltip: _hasText ? 'Send' : 'Record voice',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pulsing red dot shown while recording a voice message.
class _RecDot extends StatefulWidget {
  const _RecDot();
  @override
  State<_RecDot> createState() => _RecDotState();
}

class _RecDotState extends State<_RecDot> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 700))
        ..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween(begin: 0.3, end: 1.0).animate(_c),
      child: Container(
        width: 12,
        height: 12,
        decoration: const BoxDecoration(color: AppColors.error, shape: BoxShape.circle),
      ),
    );
  }
}

class _AttachOption extends StatelessWidget {
  const _AttachOption({required this.icon, required this.label, required this.color, required this.onTap});
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              child: Icon(icon, color: Colors.white, size: 26),
            ),
            const SizedBox(height: 6),
            Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }
}

/// Replaces the composer when the 24-hour window is closed.
class _WindowClosedBar extends StatelessWidget {
  const _WindowClosedBar({required this.onSendTemplate});
  final VoidCallback onSendTemplate;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        color: AppColors.surfaceTint,
        child: Row(
          children: [
            const Icon(Icons.schedule_rounded, size: 18, color: AppColors.textSecondary),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                '24-hour window closed. Send an approved template to reconnect.',
                style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.tonal(
              onPressed: onSendTemplate,
              style: FilledButton.styleFrom(
                visualDensity: VisualDensity.compact,
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              child: const Text('Template'),
            ),
          ],
        ),
      ),
    );
  }
}
