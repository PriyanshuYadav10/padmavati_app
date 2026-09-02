import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/providers/app_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/phone_utils.dart';
import '../../../../shared/models/contact.dart';
import '../../../../shared/widgets/gradient_button.dart';
import '../image_stamp.dart';
import '../providers/wa_providers.dart';
import 'caption_editor_screen.dart';
import 'template_compose_screen.dart';

/// Compose a message to many contacts at once. Free-form text only reaches
/// contacts within their 24-hour window; templates reach anyone (Meta rule),
/// so a shortcut to the template flow is always offered.
class BulkComposeScreen extends ConsumerStatefulWidget {
  const BulkComposeScreen({super.key, required this.recipients});

  final List<Contact> recipients;

  @override
  ConsumerState<BulkComposeScreen> createState() => _BulkComposeScreenState();
}

class _BulkComposeScreenState extends ConsumerState<BulkComposeScreen> {
  final _controller = TextEditingController();
  final _picker = ImagePicker();
  final _photos = <_Attachment>[];
  bool _sending = false;

  /// "3/12" while a photo blast is in flight, so a long send shows progress.
  String? _progress;

  /// Normalise to full WhatsApp format (with country code) so outbound goes to
  /// the same waId WhatsApp reports for the customer's replies — otherwise a
  /// reply from "917357730549" creates a separate chat from a template sent to
  /// the raw "7357730549".
  List<String> get _phones => widget.recipients
      .map((c) => PhoneUtils.toWhatsAppNumber(c.phone))
      .whereType<String>()
      .toList();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Pick any number of gallery photos to blast. Downscaled at pick time — a
  /// full-res photo makes every upload in the blast slow, and WhatsApp
  /// re-compresses anyway.
  Future<void> _addPhotos() async {
    final picked = await _picker.pickMultiImage(
      imageQuality: 85,
      maxWidth: 1600,
      maxHeight: 1600,
    );
    if (picked.isEmpty || !mounted) return;
    final firstNew = _photos.length;
    setState(() => _photos.addAll(picked.map(_Attachment.new)));
    // Same flow as a chat: go straight into the editor so text can be written
    // on the photos that were just picked.
    await _editPhotoText(initialIndex: firstNew);
  }

  /// Opens the shared caption editor to write the text that gets burned onto
  /// each photo (bottom-right, exactly as previewed). It only collects the
  /// text here — the blast itself happens from this screen's send button.
  Future<void> _editPhotoText({int initialIndex = 0}) async {
    if (_photos.isEmpty) return;
    final before = List.of(_photos);
    List<CaptionedImage>? result;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CaptionEditorScreen.multiple(
          title: 'Write on photos',
          actionIcon: Icons.check_rounded,
          initialIndex: initialIndex,
          images: [for (final a in before) FileImage(File(a.file.path))],
          initialCaptions: [for (final a in before) a.text],
          onSendAll: (entries) async => result = entries,
        ),
      ),
    );
    if (result == null || !mounted) return;
    // Photos removed inside the editor drop out here too; the entry's index
    // maps back to the list we handed it.
    setState(() {
      _photos
        ..clear()
        ..addAll([for (final e in result!) _Attachment(before[e.index].file, e.caption)]);
    });
  }

  /// Sends every attached photo to every recipient. The file is uploaded once
  /// (first recipient) and re-used for the rest, so a blast of N photos to M
  /// contacts still only costs N uploads.
  Future<void> _sendPhotos() async {
    final caption = _controller.text.trim();
    final phones = _phones;
    final repo = ref.read(waRepositoryProvider);
    final total = _photos.length * phones.length;
    var done = 0;
    var ok = 0;
    final failures = <String>[];

    setState(() {
      _sending = true;
      _progress = '0/$total';
    });
    try {
      for (var i = 0; i < _photos.length; i++) {
        // Only the first photo carries the typed message, so recipients don't
        // get the same text repeated under every image.
        final cap = i == 0 ? caption : '';
        // Burn the per-photo text into the file once, then reuse it for every
        // recipient.
        final file = await ImageStamp.stampBottomRight(
          File(_photos[i].file.path),
          _photos[i].text,
        );
        int? mediaId;
        for (final phone in phones) {
          try {
            if (mediaId == null) {
              final msg = await repo.sendMediaFile(
                to: phone,
                filePath: file.path,
                type: 'image',
                caption: cap,
              );
              mediaId = msg.media?.id;
            } else {
              await repo.sendMediaReuse(to: phone, reuseMediaId: mediaId, caption: cap);
            }
            ok++;
          } catch (e) {
            failures.add('$phone: $e');
          }
          done++;
          if (mounted) setState(() => _progress = '$done/$total');
        }
      }
      ref.read(conversationsProvider.notifier).refresh();
      if (!mounted) return;
      if (ok == 0) {
        setState(() {
          _sending = false;
          _progress = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(failures.isEmpty ? 'Nothing to send' : failures.first),
            backgroundColor: AppColors.error,
          ),
        );
        return;
      }
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(failures.isEmpty
              ? 'Sent $ok photo(s)'
              : 'Sent $ok • ${failures.length} failed (24h window may be closed)'),
          backgroundColor: failures.isEmpty ? AppColors.success : AppColors.tertiary,
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _sending = false;
          _progress = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$e'), backgroundColor: AppColors.error),
        );
      }
    }
  }

  Future<void> _sendText() async {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter a message')));
      return;
    }
    setState(() => _sending = true);
    try {
      final results = await ref.read(waRepositoryProvider).sendBulk(to: _phones, text: text);
      ref.read(conversationsProvider.notifier).refresh();
      if (!mounted) return;
      final sent = results.where((r) => r.ok).length;
      final failed = results.where((r) => !r.ok).toList();
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(failed.isEmpty
              ? 'Sent to $sent contact(s)'
              : 'Sent to $sent • ${failed.length} need a template (24h window closed)'),
          backgroundColor: failed.isEmpty ? AppColors.success : AppColors.tertiary,
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _sending = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$e'), backgroundColor: AppColors.error),
        );
      }
    }
  }

  Future<void> _openTemplate() async {
    final sent = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => TemplateComposeScreen(recipients: _phones, title: 'Send template'),
      ),
    );
    // The template screen pops with `true` once a template is sent — close this
    // compose screen too so the user lands back where they started.
    if (sent == true && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final hasPhotos = _photos.isNotEmpty;
    return Scaffold(
      appBar: AppBar(title: Text('Message ${widget.recipients.length} contact(s)')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surfaceTint,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline_rounded, size: 18, color: AppColors.textSecondary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Free-form text and photos only reach contacts who messaged you in the '
                      'last 24h. For everyone else, use an approved template.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _controller,
              maxLines: 5,
              decoration: InputDecoration(
                hintText: hasPhotos
                    ? 'Message sent with the first photo (optional)…'
                    : 'Type your message…',
              ),
            ),
            const SizedBox(height: 12),
            // ---- Photo attachments ----
            if (hasPhotos) ...[
              SizedBox(
                height: 84,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _photos.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, i) => _PhotoThumb(
                    file: File(_photos[i].file.path),
                    text: _photos[i].text,
                    onTap: _sending ? null : () => _editPhotoText(initialIndex: i),
                    onRemove: _sending ? null : () => setState(() => _photos.removeAt(i)),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Tap a photo to write text on it.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
            ],
            OutlinedButton.icon(
              onPressed: _sending ? null : _addPhotos,
              icon: const Icon(Icons.add_photo_alternate_outlined),
              label: Text(hasPhotos ? 'Add more photos' : 'Attach photos from gallery'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                foregroundColor: AppColors.secondary,
              ),
            ),
            const SizedBox(height: 16),
            GradientButton(
              label: hasPhotos
                  ? 'Send ${_photos.length} photo(s) to ${widget.recipients.length} contact(s)'
                  : 'Send as text',
              icon: hasPhotos ? Icons.photo_library_rounded : Icons.send_rounded,
              loading: _sending,
              gradient: const LinearGradient(colors: [AppColors.whatsapp, Color(0xFF128C7E)]),
              onPressed: hasPhotos ? _sendPhotos : _sendText,
            ),
            if (_progress != null) ...[
              const SizedBox(height: 8),
              Center(
                child: Text(
                  'Sending $_progress…',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _sending ? null : _openTemplate,
              icon: const Icon(Icons.description_outlined),
              label: const Text('Use an approved template instead'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                foregroundColor: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A picked photo plus the text to burn into it before sending.
class _Attachment {
  _Attachment(this.file, [this.text = '']);

  final XFile file;
  final String text;
}

/// One attached photo in the strip: tap to write text on it, × to drop it.
class _PhotoThumb extends StatelessWidget {
  const _PhotoThumb({required this.file, required this.text, this.onTap, this.onRemove});

  final File file;
  final String text;
  final VoidCallback? onTap;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        GestureDetector(
          onTap: onTap,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Stack(
              children: [
                Image.file(file, width: 84, height: 84, fit: BoxFit.cover),
                // Mirrors where ImageStamp burns the text into the real file.
                if (text.isNotEmpty)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                      color: Colors.black54,
                      child: Text(
                        text,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.right,
                        style: const TextStyle(fontSize: 9, color: Colors.white),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (onRemove != null)
          Positioned(
            top: -6,
            right: -6,
            child: GestureDetector(
              onTap: onRemove,
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: const BoxDecoration(
                  color: AppColors.error,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.close_rounded, size: 14, color: Colors.white),
              ),
            ),
          ),
      ],
    );
  }
}
