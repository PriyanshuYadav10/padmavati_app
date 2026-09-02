import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/providers/app_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/wa_template.dart';
import '../providers/wa_providers.dart';

/// Pick an approved WhatsApp template and send it to one or more recipients.
/// This is the compliant way to reach contacts outside the 24-hour window.
class TemplateComposeScreen extends ConsumerStatefulWidget {
  const TemplateComposeScreen({
    super.key,
    required this.recipients,
    this.title = 'Send template',
  });

  /// Phone numbers (E.164 or digits) to send to.
  final List<String> recipients;
  final String title;

  @override
  ConsumerState<TemplateComposeScreen> createState() => _TemplateComposeScreenState();
}

class _TemplateComposeScreenState extends ConsumerState<TemplateComposeScreen> {
  bool _sending = false;
  final _picker = ImagePicker();

  // Templates hidden from this generic list: the call-connect ones are sent via
  // icon buttons on the chat screen, and "hello_world" is Meta's sample template.
  static const Set<String> _quickTemplates = {
    'video_call_connect_v2',
    'voice_call_connect_v2',
    'hello_world',
  };

  Future<void> _send(WaTemplate template) async {
    // Templates with an image header need a picture attached first.
    String? headerImagePath;
    if (template.hasImageHeader) {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1600,
      );
      if (file == null) return; // cancelled
      headerImagePath = file.path;
    }

    final params = <String>[];
    if (template.placeholderCount > 0) {
      final filled = await _promptParams(template);
      if (filled == null) return; // cancelled
      params.addAll(filled);
    }

    setState(() => _sending = true);
    final components = params.isEmpty
        ? null
        : [
            {
              'type': 'body',
              'parameters': params.map((p) => {'type': 'text', 'text': p}).toList(),
            }
          ];
    try {
      // Upload the header image (if any) and pass its public URL.
      String? headerImageUrl;
      if (headerImagePath != null) {
        headerImageUrl =
            await ref.read(waRepositoryProvider).uploadImage(headerImagePath);
      }
      final results = await ref.read(waRepositoryProvider).sendBulk(
            to: widget.recipients,
            template: {
              'name': template.name,
              'language': template.language,
              if (components != null) 'components': components,
              if (headerImageUrl != null) 'headerImageUrl': headerImageUrl,
            },
          );
      // Refresh chats so the outbound template appears.
      ref.read(conversationsProvider.notifier).refresh();
      if (!mounted) return;
      final sent = results.where((r) => r.ok).length;
      final failed = results.where((r) => !r.ok).toList();
      Navigator.of(context).pop(true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(failed.isEmpty
              ? 'Template sent to $sent contact(s)'
              : 'Sent to $sent • ${failed.length} failed (${failed.first.error ?? 'error'})'),
          backgroundColor: failed.isEmpty ? AppColors.success : AppColors.error,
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

  /// A human-friendly label for placeholder [n] (1-based), taken from the words
  /// just before it in the template body — e.g. "Greetings {{1}}" -> "Greetings",
  /// "Hi {{1}}, your order {{2}}" -> "Hi" and "your order". Falls back to
  /// "Value {{n}}" when there's no leading text.
  static String _paramLabel(String body, int n) {
    final match = RegExp('\\{\\{\\s*$n\\s*\\}\\}').firstMatch(body);
    if (match == null) return 'Value {{$n}}';
    // Text before this placeholder, with any earlier placeholders stripped out.
    final before = body
        .substring(0, match.start)
        .replaceAll(RegExp(r'\{\{\s*\d+\s*\}\}'), ' ')
        .trim();
    if (before.isEmpty) return 'Value {{$n}}';
    // Keep the last couple of words as the hint, trimming trailing punctuation.
    final words = before.split(RegExp(r'\s+'));
    final tail = words.length <= 2 ? words : words.sublist(words.length - 2);
    final label = tail.join(' ').replaceAll(RegExp(r'[\s,.:;!?–-]+$'), '').trim();
    return label.isEmpty ? 'Value {{$n}}' : label;
  }

  Future<List<String>?> _promptParams(WaTemplate template) async {
    final controllers =
        List.generate(template.placeholderCount, (_) => TextEditingController());
    final result = await showDialog<List<String>>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Fill "${template.name}"'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(template.body, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
              const SizedBox(height: 12),
              for (var i = 0; i < controllers.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: TextField(
                    controller: controllers[i],
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      labelText: _paramLabel(template.body, i + 1),
                      helperText: 'Fills {{${i + 1}}}',
                    ),
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(context, controllers.map((c) => c.text.trim()).toList()),
            child: const Text('Continue'),
          ),
        ],
      ),
    );
    for (final c in controllers) {
      c.dispose();
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final templatesAsync = ref.watch(templatesProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(24),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8, left: 16, right: 16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'To ${widget.recipients.length} recipient(s)',
                style: const TextStyle(fontSize: 12, color: Colors.white70),
              ),
            ),
          ),
        ),
      ),
      body: Stack(
        children: [
          templatesAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => _ErrorView(message: '$e', onRetry: () => ref.invalidate(templatesProvider)),
            data: (templates) {
              final approved = templates
                  .where((t) => t.isApproved && !_quickTemplates.contains(t.name))
                  .toList();
              if (approved.isEmpty) {
                return const _ErrorView(
                  message:
                      'No approved templates yet.\nCreate & get templates approved in Meta Business Manager, then they appear here.',
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: approved.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, i) {
                  final t = approved[i];
                  return Card(
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: const BorderSide(color: AppColors.border),
                    ),
                    child: ListTile(
                      title: Text(t.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 4),
                          Text(t.body, maxLines: 3, overflow: TextOverflow.ellipsis),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Text('${t.language} • ${t.category}',
                                  style: const TextStyle(fontSize: 11, color: AppColors.textHint)),
                              if (t.hasImageHeader) ...[
                                const SizedBox(width: 8),
                                const Icon(Icons.image_rounded, size: 13, color: AppColors.whatsapp),
                                const SizedBox(width: 2),
                                const Text('Attach image',
                                    style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.whatsapp)),
                              ],
                            ],
                          ),
                        ],
                      ),
                      trailing: const Icon(Icons.send_rounded, color: AppColors.whatsapp),
                      onTap: _sending ? null : () => _send(t),
                    ),
                  );
                },
              );
            },
          ),
          if (_sending)
            Container(
              color: Colors.black26,
              child: const Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, this.onRetry});
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.description_outlined, size: 48, color: AppColors.textHint),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textSecondary)),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh_rounded), label: const Text('Retry')),
            ],
          ],
        ),
      ),
    );
  }
}
