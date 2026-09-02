import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../domain/wa_conversation.dart';
import '../providers/starred_messages.dart';
import '../providers/wa_providers.dart';
import '../wa_format.dart';
import 'chat_screen.dart';

/// Every message the user has starred across all chats, newest first.
/// Tap opens the chat it belongs to; the star toggle un-stars it.
class StarredMessagesScreen extends ConsumerWidget {
  const StarredMessagesScreen({super.key});

  void _open(BuildContext context, WidgetRef ref, StarredMessage s) {
    final chats = ref.read(conversationsProvider).value ?? const <WaConversation>[];
    WaConversation? conv;
    for (final c in chats) {
      if (c.id == s.conversationId) {
        conv = c;
        break;
      }
    }
    if (conv == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('That chat is no longer available')),
      );
      return;
    }
    final resolved = conv;
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ChatScreen(conversation: resolved)),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(starredMessagesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Starred messages')),
      body: items.isEmpty
          ? const EmptyState(
              icon: Icons.star_border_rounded,
              title: 'No starred messages',
              message:
                  'Long-press a message in a chat, then tap the star to save it here.',
            )
          : ListView.separated(
              itemCount: items.length,
              separatorBuilder: (_, _) =>
                  const Divider(height: 1, indent: 72, color: AppColors.border),
              itemBuilder: (_, i) {
                final s = items[i];
                return Dismissible(
                  key: ValueKey(s.id),
                  direction: DismissDirection.endToStart,
                  onDismissed: (_) {
                    ref.read(starredMessagesProvider.notifier).remove(s.id);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Removed from starred')),
                    );
                  },
                  background: Container(
                    color: AppColors.error,
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 20),
                    child: const Icon(Icons.star_border_rounded, color: Colors.white),
                  ),
                  child: ListTile(
                    onTap: () => _open(context, ref, s),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  leading: CircleAvatar(
                    radius: 22,
                    backgroundColor: AppColors.accentFor(s.conversationName),
                    child: Text(
                      s.conversationName.isNotEmpty
                          ? s.conversationName[0].toUpperCase()
                          : '?',
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                  title: Row(
                    children: [
                      Expanded(
                        child: Text(
                          s.conversationName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      Text(
                        WaFormat.listTime(s.timestamp),
                        style: const TextStyle(fontSize: 11, color: AppColors.textHint),
                      ),
                    ],
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Row(
                      children: [
                        Icon(
                          s.isOutbound
                              ? Icons.call_made_rounded
                              : Icons.call_received_rounded,
                          size: 13,
                          color: AppColors.textHint,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            s.preview,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: AppColors.textSecondary),
                          ),
                        ),
                      ],
                    ),
                  ),
                  trailing: IconButton(
                    tooltip: 'Unstar',
                    icon: const Icon(Icons.star_rounded, color: AppColors.tertiary),
                    onPressed: () =>
                        ref.read(starredMessagesProvider.notifier).remove(s.id),
                  ),
                  ),
                );
              },
            ),
    );
  }
}
