import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/wa_conversation.dart';
import '../providers/wa_providers.dart';

/// Picks recipients from existing WhatsApp **chat contacts** (conversations).
/// Returns the chosen conversations, or null if cancelled.
class ChatRecipientPicker extends ConsumerStatefulWidget {
  const ChatRecipientPicker({super.key, this.title = 'Send to'});

  final String title;

  static Future<List<WaConversation>?> show(BuildContext context, {String title = 'Send to'}) {
    return Navigator.of(context).push<List<WaConversation>>(
      MaterialPageRoute(builder: (_) => ChatRecipientPicker(title: title)),
    );
  }

  @override
  ConsumerState<ChatRecipientPicker> createState() => _ChatRecipientPickerState();
}

class _ChatRecipientPickerState extends ConsumerState<ChatRecipientPicker> {
  final _selected = <int>{}; // conversation ids
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(conversationsProvider).value ?? const [];
    final q = _query.trim().toLowerCase();
    final chats = q.isEmpty
        ? all
        : all
            .where((c) =>
                c.displayName.toLowerCase().contains(q) || c.waId.contains(q))
            .toList();

    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      floatingActionButton: _selected.isNotEmpty
          ? FloatingActionButton.extended(
              backgroundColor: AppColors.whatsapp,
              onPressed: () => _confirm(all),
              icon: const Icon(Icons.send_rounded, color: Colors.white),
              label: Text('Send (${_selected.length})',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: const InputDecoration(
                hintText: 'Search chats…',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
          ),
          Expanded(
            child: chats.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'No chats yet.\nContacts appear here once you have a conversation with them.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                  )
                : ListView.builder(
                    itemCount: chats.length,
                    itemBuilder: (_, i) {
                      final c = chats[i];
                      final sel = _selected.contains(c.id);
                      return ListTile(
                        onTap: () => _toggle(c.id),
                        leading: CircleAvatar(
                          backgroundColor: AppColors.accentFor(c.displayName),
                          child: Text(
                            c.displayName.isNotEmpty ? c.displayName[0].toUpperCase() : '?',
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                        title: Text(c.displayName),
                        subtitle: Text('+${c.waId}'),
                        trailing: Checkbox(
                          value: sel,
                          onChanged: (_) => _toggle(c.id),
                          activeColor: AppColors.primary,
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  void _toggle(int id) {
    setState(() {
      _selected.contains(id) ? _selected.remove(id) : _selected.add(id);
    });
  }

  void _confirm(List<WaConversation> all) {
    final chosen = all.where((c) => _selected.contains(c.id)).toList();
    Navigator.of(context).pop(chosen);
  }
}
