import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../providers/settings_provider.dart';

/// Manage the saved WhatsApp message templates (add / edit / delete).
class MessageTemplatesSheet extends ConsumerStatefulWidget {
  const MessageTemplatesSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => const MessageTemplatesSheet(),
    );
  }

  @override
  ConsumerState<MessageTemplatesSheet> createState() => _MessageTemplatesSheetState();
}

class _MessageTemplatesSheetState extends ConsumerState<MessageTemplatesSheet> {
  late List<String> _templates;

  @override
  void initState() {
    super.initState();
    _templates = [...ref.read(settingsProvider).messageTemplates];
  }

  Future<void> _editTemplate({int? index}) async {
    final controller = TextEditingController(text: index != null ? _templates[index] : '');
    final result = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(index == null ? 'New Template' : 'Edit Template'),
        content: TextField(
          controller: controller,
          maxLines: 4,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Message text...'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (result == null || result.isEmpty) return;
    setState(() {
      if (index == null) {
        _templates.add(result);
      } else {
        _templates[index] = result;
      }
    });
    await ref.read(settingsProvider.notifier).saveTemplates(_templates);
  }

  Future<void> _delete(int index) async {
    setState(() => _templates.removeAt(index));
    await ref.read(settingsProvider.notifier).saveTemplates(_templates);
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.6,
      maxChildSize: 0.9,
      builder: (_, scrollController) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Column(
          children: [
            Row(
              children: [
                Text('Message Templates', style: Theme.of(context).textTheme.titleMedium),
                const Spacer(),
                IconButton(
                  onPressed: () => _editTemplate(),
                  icon: const Icon(Icons.add_circle_rounded, color: AppColors.primary),
                  tooltip: 'Add template',
                ),
              ],
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _templates.isEmpty
                  ? const Center(child: Text('No templates yet. Tap + to add one.'))
                  : ListView.separated(
                      controller: scrollController,
                      itemCount: _templates.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (_, i) => Card(
                        child: ListTile(
                          title: Text(_templates[i], maxLines: 3, overflow: TextOverflow.ellipsis),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit_rounded, size: 20),
                                onPressed: () => _editTemplate(index: i),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_rounded, size: 20, color: AppColors.error),
                                onPressed: () => _delete(i),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
