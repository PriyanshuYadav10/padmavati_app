import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/wa_message.dart';
import '../../domain/wa_template.dart';
import '../media_saver.dart';
import '../providers/wa_providers.dart';
import '../screens/video_player_screen.dart';
import '../wa_format.dart';
import 'audio_bubble.dart';
import 'full_image_viewer.dart';

/// A single chat bubble: outbound (green, right) or inbound (white, left),
/// rendering text, image or document content, plus time and status ticks.
class MessageBubble extends ConsumerWidget {
  const MessageBubble({super.key, required this.message, this.starred = false});

  final WaMessage message;
  final bool starred;

  static const _outbound = Color(0xFFDCF8C6); // WhatsApp bubble green
  static const _inbound = Colors.white;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final out = message.isOutbound;
    return Align(
      alignment: out ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
        margin: const EdgeInsets.symmetric(vertical: 3, horizontal: 8),
        padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
        decoration: BoxDecoration(
          color: out ? _outbound : _inbound,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(12),
            topRight: const Radius.circular(12),
            bottomLeft: Radius.circular(out ? 12 : 2),
            bottomRight: Radius.circular(out ? 2 : 12),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 2,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (message.type == 'template')
              ..._templateContent(ref)
            else ...[
              if (message.isImage && message.media?.url != null) _image(context),
              if (message.isDocument) _document(context),
              if (message.isAudio && message.media?.url != null) AudioBubble(url: message.media!.url!),
              if (message.isVideo && message.media?.url != null) _video(context),
              if ((message.body ?? '').isNotEmpty)
                Padding(
                  padding: EdgeInsets.only(top: message.isMedia ? 6 : 0),
                  child: Text(
                    message.body!,
                    style: const TextStyle(fontSize: 15, color: AppColors.textPrimary),
                  ),
                ),
            ],
            const SizedBox(height: 2),
            _meta(out),
          ],
        ),
      ),
    );
  }

  /// Template message: show the template's actual text (description) with a
  /// small "Template" tag, instead of the raw "[template: name]" placeholder.
  List<Widget> _templateContent(WidgetRef ref) {
    final name = _templateName(message.body);
    final templates = ref.watch(templatesProvider).value;
    WaTemplate? tpl;
    if (templates != null && name != null) {
      for (final t in templates) {
        if (t.name == name) {
          tpl = t;
          break;
        }
      }
    }
    final body = tpl?.body.trim() ?? '';
    final text = body.isNotEmpty
        ? body
        : (name ?? message.body ?? '').replaceAll('_', ' ');
    return [
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.campaign_rounded, size: 13, color: AppColors.textHint),
          const SizedBox(width: 4),
          Text(
            'Template',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.textHint,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
      const SizedBox(height: 4),
      Text(text, style: const TextStyle(fontSize: 15, color: AppColors.textPrimary)),
    ];
  }

  static String? _templateName(String? body) {
    if (body == null) return null;
    return RegExp(r'\[template:\s*([^\]]+)\]').firstMatch(body)?.group(1)?.trim();
  }

  /// Video: a tappable thumbnail-ish tile that opens the in-app player.
  Widget _video(BuildContext context) {
    return GestureDetector(
      onTap: () => VideoPlayerScreen.open(context, message.media!.url!, caption: message.body),
      child: Container(
        height: 150,
        width: 220,
        decoration: BoxDecoration(
          color: Colors.black87,
          borderRadius: BorderRadius.circular(8),
        ),
        alignment: Alignment.center,
        child: Container(
          width: 54,
          height: 54,
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.85), shape: BoxShape.circle),
          child: const Icon(Icons.play_arrow_rounded, color: Colors.black87, size: 34),
        ),
      ),
    );
  }

  Widget _image(BuildContext context) {
    final url = message.media!.url!;
    return GestureDetector(
      onTap: () => FullImageViewer.open(context, url, caption: message.body),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 280),
          child: Image.network(
            url,
            fit: BoxFit.cover,
            loadingBuilder: (c, child, prog) => prog == null
                ? child
                : const SizedBox(
                    height: 180,
                    width: 220,
                    child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                  ),
            errorBuilder: (_, _, _) => const SizedBox(
              height: 140,
              width: 200,
              child: Icon(Icons.broken_image_outlined, color: AppColors.textHint),
            ),
          ),
        ),
      ),
    );
  }

  Widget _document(BuildContext context) {
    final media = message.media;
    return InkWell(
      onTap: () {
        final url = media?.url;
        if (url != null) {
          MediaSaver.openInApp(url, name: media?.filename ?? '');
        }
      },
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.insert_drive_file_rounded, color: AppColors.primary, size: 32),
            const SizedBox(width: 8),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    media?.filename ?? 'Document',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                  if ((media?.size ?? 0) > 0)
                    Text(
                      WaFormat.humanSize(media!.size),
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _meta(bool out) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        if (starred) ...[
          const Icon(Icons.star_rounded, size: 12, color: AppColors.textHint),
          const SizedBox(width: 3),
        ],
        Text(
          WaFormat.bubbleTime(message.timestamp),
          style: const TextStyle(fontSize: 10.5, color: AppColors.textHint),
        ),
        if (out) ...[
          const SizedBox(width: 3),
          _StatusTicks(status: message.status),
        ],
      ],
    );
  }
}

/// ✓ sent, ✓✓ delivered, ✓✓ (blue) read, ⚠ failed.
class _StatusTicks extends StatelessWidget {
  const _StatusTicks({required this.status});
  final String status;

  @override
  Widget build(BuildContext context) {
    if (status == 'failed') {
      return const Icon(Icons.error_outline_rounded, size: 13, color: AppColors.error);
    }
    if (status == 'pending') {
      return const Icon(Icons.access_time_rounded, size: 12, color: AppColors.textHint);
    }
    final read = status == 'read';
    final delivered = status == 'delivered' || read;
    return Icon(
      delivered ? Icons.done_all_rounded : Icons.done_rounded,
      size: 15,
      color: read ? const Color(0xFF34B7F1) : AppColors.textHint,
    );
  }
}
