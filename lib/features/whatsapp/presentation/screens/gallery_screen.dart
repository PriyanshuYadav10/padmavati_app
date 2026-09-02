import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/app_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../domain/wa_conversation.dart';
import '../../domain/wa_message.dart';
import '../providers/wa_providers.dart';
import '../widgets/chat_recipient_picker.dart';
import '../widgets/full_image_viewer.dart';
import 'caption_editor_screen.dart';

/// Gallery of every image sent/received across all chats.
/// - Single tap → open the image full-screen.
/// - Long press → enter multi-select; then pick chat contacts and send.
class GalleryScreen extends ConsumerStatefulWidget {
  const GalleryScreen({super.key});

  @override
  ConsumerState<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends ConsumerState<GalleryScreen> {
  final _selected = <int>{}; // message ids
  bool _sending = false;

  bool get _selecting => _selected.isNotEmpty;

  void _toggle(WaMessage m) {
    setState(() {
      _selected.contains(m.id) ? _selected.remove(m.id) : _selected.add(m.id);
    });
  }

  Future<void> _startSend(List<WaMessage> photos) async {
    final chosen = _selected.toList();
    final selectedPhotos = photos.where((p) => chosen.contains(p.id)).toList();
    if (selectedPhotos.isEmpty) return;

    // Pick recipients from existing chat contacts (conversations).
    final recipients = await ChatRecipientPicker.show(context, title: 'Send to');
    if (recipients == null || recipients.isEmpty || !mounted) return;

    if (selectedPhotos.length == 1) {
      // Single photo → caption editor with the text overlaid bottom-right.
      final photo = selectedPhotos.first;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => CaptionEditorScreen(
            image: NetworkImage(photo.media!.url!),
            recipientLabel:
                recipients.length == 1 ? recipients.first.displayName : '${recipients.length} chats',
            onSend: (caption) => _sendToRecipients([photo], recipients, caption),
          ),
        ),
      );
    } else {
      // Multiple photos → one shared caption dialog, then blast.
      final caption = await _askCaption();
      if (caption == null || !mounted) return;
      await _runWithOverlay(() => _sendToRecipients(selectedPhotos, recipients, caption));
    }
    if (mounted) setState(_selected.clear);
  }

  Future<String?> _askCaption() async {
    final controller = TextEditingController();
    try {
      return await showDialog<String>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Add a caption (optional)'),
          content: TextField(
            controller: controller,
            autofocus: true,
            maxLines: 3,
            decoration: const InputDecoration(hintText: 'Caption for all photos…'),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            FilledButton(
              onPressed: () => Navigator.pop(context, controller.text.trim()),
              child: const Text('Send'),
            ),
          ],
        ),
      );
    } finally {
      controller.dispose();
    }
  }

  /// Sends each photo to each chat recipient (reusing the already-uploaded media).
  Future<void> _sendToRecipients(
      List<WaMessage> photos, List<WaConversation> recipients, String caption) async {
    final repo = ref.read(waRepositoryProvider);
    var ok = 0;
    final failures = <String>[];
    for (final photo in photos) {
      for (final c in recipients) {
        try {
          await repo.sendMediaReuse(
              conversationId: c.id, reuseMediaId: photo.media!.id, caption: caption);
          ok++;
        } catch (e) {
          failures.add('${c.displayName}: $e');
        }
      }
    }
    ref.read(conversationsProvider.notifier).refresh();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(failures.isEmpty
            ? 'Sent $ok photo(s)'
            : 'Sent $ok • ${failures.length} failed (${failures.first})'),
        backgroundColor: failures.isEmpty ? AppColors.success : AppColors.error,
      ),
    );
  }

  Future<void> _runWithOverlay(Future<void> Function() task) async {
    setState(() => _sending = true);
    try {
      await task();
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(galleryProvider);

    return PopScope(
      canPop: !_selecting,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(_selected.clear);
      },
      child: Scaffold(
      appBar: AppBar(
        title: Text(_selecting ? '${_selected.length} selected' : 'Gallery'),
        leading: _selecting
            ? IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => setState(_selected.clear))
            : null,
        actions: [
          if (!_selecting)
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              onPressed: () => ref.read(galleryProvider.notifier).refresh(),
            ),
        ],
      ),
      floatingActionButton: _selecting
          ? FloatingActionButton.extended(
              backgroundColor: AppColors.whatsapp,
              onPressed: _sending ? null : () => _startSend(async.value ?? const []),
              icon: const Icon(Icons.send_rounded, color: Colors.white),
              label: const Text('Send', style: TextStyle(color: Colors.white)),
            )
          : null,
      body: Stack(
        children: [
          async.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => EmptyState(
              icon: Icons.cloud_off_rounded,
              title: 'Could not load gallery',
              message: '$e',
              action: OutlinedButton.icon(
                onPressed: () => ref.read(galleryProvider.notifier).refresh(),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Retry'),
              ),
            ),
            data: (photos) {
              // De-duplicate: the same file (e.g. forwarded/re-sent media) shows
              // up as several messages but points at one URL — show it once.
              final seenUrls = <String>{};
              final withUrl = <WaMessage>[];
              for (final p in photos) {
                final url = p.media?.url;
                if (url == null) continue;
                if (seenUrls.add(url)) withUrl.add(p);
              }
              if (withUrl.isEmpty) {
                return const EmptyState(
                  icon: Icons.photo_library_outlined,
                  title: 'No photos yet',
                  message: 'Photos you send or receive on WhatsApp appear here.',
                );
              }
              return RefreshIndicator(
                color: AppColors.primary,
                onRefresh: () => ref.read(galleryProvider.notifier).refresh(),
                child: GridView.builder(
                  padding: const EdgeInsets.all(3),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 3,
                    mainAxisSpacing: 3,
                  ),
                  itemCount: withUrl.length,
                  itemBuilder: (_, i) {
                    final photo = withUrl[i];
                    return _GalleryTile(
                      photo: photo,
                      selected: _selected.contains(photo.id),
                      selecting: _selecting,
                      onTap: () {
                        if (_selecting) {
                          _toggle(photo); // in select mode, tap toggles
                        } else {
                          FullImageViewer.open(context, photo.media!.url!, caption: photo.body);
                        }
                      },
                      onLongPress: () => _toggle(photo), // long press starts selection
                    );
                  },
                ),
              );
            },
          ),
          if (_sending)
            Container(color: Colors.black38, child: const Center(child: CircularProgressIndicator())),
        ],
      ),
      ),
    );
  }
}

class _GalleryTile extends StatelessWidget {
  const _GalleryTile({
    required this.photo,
    required this.selected,
    required this.selecting,
    required this.onTap,
    required this.onLongPress,
  });

  final WaMessage photo;
  final bool selected;
  final bool selecting;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.network(
            photo.media!.url!,
            fit: BoxFit.cover,
            loadingBuilder: (c, child, prog) =>
                prog == null ? child : Container(color: AppColors.surfaceTint),
            errorBuilder: (_, _, _) =>
                Container(color: AppColors.surfaceTint, child: const Icon(Icons.broken_image_outlined)),
          ),
          if (photo.isOutbound)
            const Positioned(
              left: 4,
              bottom: 4,
              child: Icon(Icons.call_made_rounded, size: 14, color: Colors.white),
            ),
          if (selecting)
            Container(
              color: selected ? AppColors.primary.withValues(alpha: 0.35) : Colors.black12,
              alignment: Alignment.topRight,
              padding: const EdgeInsets.all(4),
              child: Icon(
                selected ? Icons.check_circle_rounded : Icons.circle_outlined,
                color: Colors.white,
                size: 22,
              ),
            ),
        ],
      ),
    );
  }
}
