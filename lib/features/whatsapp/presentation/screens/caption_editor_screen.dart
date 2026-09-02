import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// One image of the batch as it stood when the user tapped send, paired with
/// the caption typed for it. [index] is its position in the list originally
/// handed to the editor, so callers can map back to their own files even after
/// the user has removed some photos.
class CaptionedImage {
  const CaptionedImage(this.index, this.caption);

  final int index;
  final String caption;
}

/// Shown after picking one or more images and BEFORE sending. The user types a
/// caption per image, which is previewed overlaid on that image (bottom-right,
/// stacked over it), then taps send. [onSendAll] performs the actual
/// upload/send; this screen pops itself on success and surfaces errors inline.
class CaptionEditorScreen extends StatefulWidget {
  /// Single image — [onSend] receives the one caption.
  CaptionEditorScreen({
    super.key,
    required ImageProvider image,
    required Future<void> Function(String caption) onSend,
    this.recipientLabel,
    String initialCaption = '',
  })  : images = [image],
        initialCaptions = [initialCaption],
        onSendAll = ((entries) => onSend(entries.first.caption)),
        actionIcon = Icons.send_rounded,
        title = null,
        initialIndex = 0;

  /// Several images — [onSendAll] receives the images still in the batch, in
  /// order, each carrying its caption and its index in [images].
  const CaptionEditorScreen.multiple({
    super.key,
    required this.images,
    required this.onSendAll,
    this.recipientLabel,
    this.initialCaptions = const [],
    this.actionIcon = Icons.send_rounded,
    this.title,
    this.initialIndex = 0,
  });

  final List<ImageProvider> images;
  final String? recipientLabel;

  /// Optional starting caption per image; missing entries default to empty.
  final List<String> initialCaptions;

  /// Perform the send. Throw to keep the editor open and show the error.
  final Future<void> Function(List<CaptionedImage> entries) onSendAll;

  /// Icon on the action button — a tick when the editor only collects captions
  /// and the caller sends later, rather than sending straight from here.
  final IconData actionIcon;

  /// Overrides the app-bar title (which otherwise names the recipient).
  final String? title;

  /// Photo to open on, e.g. when re-opening to edit one particular image.
  final int initialIndex;

  @override
  State<CaptionEditorScreen> createState() => _CaptionEditorScreenState();
}

class _CaptionEditorScreenState extends State<CaptionEditorScreen> {
  late final List<ImageProvider> _images = List.of(widget.images);
  // Position of each surviving image in widget.images — kept in step with
  // _images so a removal here doesn't shift what the caller ends up sending.
  late final List<int> _sourceIndexes = List.generate(widget.images.length, (i) => i);
  late final List<TextEditingController> _controllers = List.generate(
    widget.images.length,
    (i) => TextEditingController(
      text: i < widget.initialCaptions.length ? widget.initialCaptions[i] : '',
    ),
  );
  late final PageController _pageController = PageController(initialPage: _index);
  late int _index =
      widget.initialIndex.clamp(0, widget.images.isEmpty ? 0 : widget.images.length - 1);
  bool _sending = false;

  TextEditingController get _controller => _controllers[_index];

  @override
  void initState() {
    super.initState();
    for (final c in _controllers) {
      c.addListener(_onCaptionChanged);
    }
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.removeListener(_onCaptionChanged);
      c.dispose();
    }
    _pageController.dispose();
    super.dispose();
  }

  void _onCaptionChanged() {
    if (mounted) setState(() {});
  }

  /// Drop the image currently on screen from the batch (multi-select only).
  void _removeCurrent() {
    if (_images.length <= 1) return;
    final removed = _index;
    setState(() {
      _images.removeAt(removed);
      _sourceIndexes.removeAt(removed);
      final c = _controllers.removeAt(removed);
      c.removeListener(_onCaptionChanged);
      c.dispose();
      if (_index >= _images.length) _index = _images.length - 1;
    });
    // The PageView rebuilt with one fewer page; keep it on the same slot.
    _pageController.jumpToPage(_index);
  }

  Future<void> _send() async {
    if (_sending) return;
    setState(() => _sending = true);
    try {
      await widget.onSendAll([
        for (var i = 0; i < _controllers.length; i++)
          CaptionedImage(_sourceIndexes[i], _controllers[i].text.trim()),
      ]);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() => _sending = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$e'), backgroundColor: AppColors.error),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final multiple = _images.length > 1;
    final title = widget.title ??
        (widget.recipientLabel == null ? 'Add caption' : 'To ${widget.recipientLabel}');
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
          multiple ? '$title  ·  ${_index + 1}/${_images.length}' : title,
          style: const TextStyle(fontSize: 16),
        ),
        actions: [
          if (multiple && !_sending)
            IconButton(
              onPressed: _removeCurrent,
              icon: const Icon(Icons.delete_outline_rounded),
              tooltip: 'Remove this photo',
            ),
        ],
      ),
      body: Column(
        children: [
          // ---- Image preview with the caption stacked at bottom-right ----
          Expanded(
            child: PageView.builder(
              controller: _pageController,
              itemCount: _images.length,
              onPageChanged: (i) => setState(() => _index = i),
              itemBuilder: (context, i) => _Preview(
                image: _images[i],
                caption: _controllers[i].text.trim(),
              ),
            ),
          ),
          // ---- Thumbnail strip (only when sending several) ----
          if (multiple)
            SizedBox(
              height: 64,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                itemCount: _images.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final selected = i == _index;
                  return GestureDetector(
                    onTap: () => _pageController.jumpToPage(i),
                    child: Container(
                      width: 52,
                      height: 52,
                      margin: const EdgeInsets.symmetric(vertical: 6),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: selected ? AppColors.whatsapp : Colors.white24,
                          width: selected ? 2 : 1,
                        ),
                        image: DecorationImage(image: _images[i], fit: BoxFit.cover),
                      ),
                    ),
                  );
                },
              ),
            ),
          // ---- Caption input + send ----
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      // Rebuild the field when the page changes so it edits the
                      // caption belonging to the image on screen.
                      key: ValueKey(_controller),
                      controller: _controller,
                      minLines: 1,
                      maxLines: 4,
                      style: const TextStyle(color: Colors.white),
                      cursorColor: AppColors.primary,
                      decoration: InputDecoration(
                        hintText: 'Add a caption…',
                        hintStyle: const TextStyle(color: Colors.white54),
                        filled: true,
                        fillColor: Colors.white12,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: _sending ? null : _send,
                    child: Container(
                      width: 52,
                      height: 52,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(colors: [AppColors.whatsapp, Color(0xFF128C7E)]),
                      ),
                      child: _sending
                          ? const Padding(
                              padding: EdgeInsets.all(15),
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : Stack(
                              alignment: Alignment.center,
                              children: [
                                Icon(widget.actionIcon, color: Colors.white),
                                if (multiple)
                                  Positioned(
                                    right: 2,
                                    bottom: 2,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        '${_images.length}',
                                        style: const TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.whatsapp,
                                        ),
                                      ),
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
        ],
      ),
    );
  }
}

/// One page of the pager: the photo with its caption overlaid bottom-right,
/// matching where [ImageStamp] burns it into the file on send.
class _Preview extends StatelessWidget {
  const _Preview({required this.image, required this.caption});

  final ImageProvider image;
  final String caption;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Stack(
        children: [
          Positioned.fill(child: Image(image: image, fit: BoxFit.contain)),
          if (caption.isNotEmpty)
            Positioned(
              right: 12,
              bottom: 12,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.of(context).size.width * 0.7,
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    caption,
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      height: 1.25,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
