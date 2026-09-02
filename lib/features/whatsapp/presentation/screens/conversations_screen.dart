import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/models/contact.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../domain/wa_conversation.dart';
import '../providers/wa_providers.dart';
import '../wa_format.dart';
import 'bulk_compose_screen.dart';
import 'chat_screen.dart';

/// Chats tab — list of WhatsApp conversations with unread badges, auto-refreshed.
class ConversationsScreen extends ConsumerStatefulWidget {
  const ConversationsScreen({super.key});

  @override
  ConsumerState<ConversationsScreen> createState() => _ConversationsScreenState();
}

class _ConversationsScreenState extends ConsumerState<ConversationsScreen> {
  Timer? _timer;
  final _selected = <int>{}; // conversation ids in multi-select mode
  bool _deleting = false;

  bool get _selecting => _selected.isNotEmpty;

  @override
  void initState() {
    super.initState();
    // Light-touch polling so the list stays current without a socket.
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      // Don't refresh mid-selection — it would fight the user's taps.
      if (!_selecting) ref.read(conversationsProvider.notifier).refresh();
    });
  }

  void _toggle(WaConversation conv) {
    setState(() {
      _selected.contains(conv.id) ? _selected.remove(conv.id) : _selected.add(conv.id);
    });
  }

  void _clearSelection() => setState(_selected.clear);

  /// Opens the compose screen for the selected chats — send free-form text
  /// (for those within their 24h window) or an approved template to everyone.
  void _composeToSelected(List<WaConversation> all) {
    final recipients = all
        .where((c) => _selected.contains(c.id))
        .map((c) => Contact(name: c.displayName, phone: c.waId))
        .toList();
    if (recipients.isEmpty) return;
    _clearSelection();
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => BulkComposeScreen(recipients: recipients)),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _openChat(WaConversation conv) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ChatScreen(conversation: conv)),
    );
  }

  /// Confirm and delete every selected chat.
  Future<void> _deleteSelected() async {
    final count = _selected.length;
    if (count == 0) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Delete $count chat${count == 1 ? '' : 's'}?'),
        content: const Text('Removes them from this app (not from WhatsApp).'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _deleting = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final ids = _selected.toList();
      final deleted = await ref.read(conversationsProvider.notifier).removeMany(ids);
      if (!mounted) return;
      _clearSelection();
      final failed = count - deleted;
      messenger.showSnackBar(SnackBar(
        content: Text(failed == 0
            ? '$deleted chat${deleted == 1 ? '' : 's'} deleted'
            : '$deleted deleted • $failed failed'),
        backgroundColor: failed == 0 ? null : AppColors.error,
      ));
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(conversationsProvider);

    return PopScope(
      canPop: !_selecting,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _clearSelection();
      },
      child: Scaffold(
      appBar: _selecting
          ? AppBar(
              backgroundColor: AppColors.primary,
              leading: IconButton(
                icon: const Icon(Icons.close_rounded),
                onPressed: _clearSelection,
              ),
              title: Text('${_selected.length} selected'),
              actions: [
                IconButton(
                  tooltip: 'Select all',
                  icon: const Icon(Icons.select_all_rounded),
                  onPressed: () {
                    final all = async.value ?? const <WaConversation>[];
                    setState(() => _selected.addAll(all.map((c) => c.id)));
                  },
                ),
                IconButton(
                  tooltip: 'Send message or template',
                  icon: const Icon(Icons.send_rounded),
                  onPressed: () => _composeToSelected(async.value ?? const []),
                ),
                IconButton(
                  tooltip: 'Delete',
                  icon: const Icon(Icons.delete_outline_rounded),
                  onPressed: _deleting ? null : _deleteSelected,
                ),
              ],
            )
          : AppBar(
              title: const Text('Chats'),
              actions: [
                IconButton(
                  icon: const Icon(Icons.refresh_rounded),
                  onPressed: () => ref.read(conversationsProvider.notifier).refresh(),
                ),
              ],
            ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => EmptyState(
          icon: Icons.cloud_off_rounded,
          title: 'Could not load chats',
          message: '$e',
          action: OutlinedButton.icon(
            onPressed: () => ref.invalidate(conversationsProvider),
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Retry'),
          ),
        ),
        data: (chats) {
          if (chats.isEmpty) {
            return const EmptyState(
              icon: Icons.chat_bubble_outline_rounded,
              title: 'No conversations yet',
              message:
                  'When a customer messages your WhatsApp number, or you send a template, the chat appears here.',
            );
          }
          return _chatList(chats, '');
        },
      ),
      ),
    );
  }

  Widget _chatList(List<WaConversation> chats, String emptyMessage) {
    if (chats.isEmpty) {
      return EmptyState(
        icon: Icons.chat_bubble_outline_rounded,
        title: 'Nothing here',
        message: emptyMessage,
      );
    }
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => ref.read(conversationsProvider.notifier).refresh(),
      child: ListView.separated(
        itemCount: chats.length,
        separatorBuilder: (_, _) =>
            const Divider(height: 1, indent: 76, color: AppColors.border),
        itemBuilder: (_, i) => _ConversationTile(
          conv: chats[i],
          selecting: _selecting,
          selected: _selected.contains(chats[i].id),
          onTap: () => _selecting ? _toggle(chats[i]) : _openChat(chats[i]),
          onLongPress: () => _toggle(chats[i]),
        ),
      ),
    );
  }
}

/// WhatsApp-style last-message preview: shows an icon + friendly label for
/// media/system messages (e.g. 📷 Photo), or the plain text for normal messages.
class _Preview extends StatelessWidget {
  const _Preview({required this.raw, required this.fallback, required this.bold});

  final String raw;
  final String fallback;
  final bool bold;

  static const _map = <String, (IconData, String)>{
    '[image]': (Icons.photo_rounded, 'Photo'),
    '[video]': (Icons.videocam_rounded, 'Video'),
    '[document]': (Icons.insert_drive_file_rounded, 'Document'),
    '[audio]': (Icons.mic_rounded, 'Voice message'),
    '[sticker]': (Icons.emoji_emotions_rounded, 'Sticker'),
    '[location]': (Icons.location_on_rounded, 'Location'),
    '[contacts]': (Icons.person_rounded, 'Contact'),
    '[unsupported]': (Icons.block_rounded, 'Unsupported message'),
    '[other]': (Icons.chat_rounded, 'Message'),
  };

  @override
  Widget build(BuildContext context) {
    final color = bold ? AppColors.textPrimary : AppColors.textSecondary;
    final style = TextStyle(color: color, fontWeight: bold ? FontWeight.w600 : FontWeight.normal);

    if (raw.isEmpty) {
      return Text(fallback, maxLines: 1, overflow: TextOverflow.ellipsis, style: style);
    }

    IconData? icon;
    String text = raw;
    final hit = _map[raw];
    if (hit != null) {
      icon = hit.$1;
      text = hit.$2;
    } else if (raw.startsWith('[template')) {
      icon = Icons.campaign_rounded;
      text = 'Template message';
    }

    if (icon == null) {
      return Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: style);
    }
    return Row(
      children: [
        Icon(icon, size: 15, color: color),
        const SizedBox(width: 4),
        Expanded(child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: style)),
      ],
    );
  }
}

class _ConversationTile extends StatelessWidget {
  const _ConversationTile({
    required this.conv,
    required this.onTap,
    this.onLongPress,
    this.selecting = false,
    this.selected = false,
  });
  final WaConversation conv;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final bool selecting;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final hasUnread = conv.unreadCount > 0;
    return ListTile(
      onTap: onTap,
      onLongPress: onLongPress,
      selected: selected,
      selectedTileColor: AppColors.primary.withValues(alpha: 0.12),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      leading: Stack(
        clipBehavior: Clip.none,
        children: [
          CircleAvatar(
            radius: 26,
            backgroundColor: AppColors.accentFor(conv.displayName),
            child: Text(
              conv.displayName.isNotEmpty ? conv.displayName[0].toUpperCase() : '?',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
            ),
          ),
          if (selecting)
            Positioned(
              right: -2,
              bottom: -2,
              child: Icon(
                selected ? Icons.check_circle_rounded : Icons.circle_outlined,
                size: 20,
                color: selected ? AppColors.primary : AppColors.textHint,
              ),
            ),
        ],
      ),
      title: Text(
        conv.displayName,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontWeight: hasUnread ? FontWeight.w700 : FontWeight.w600),
      ),
      subtitle: _Preview(raw: conv.lastMessage, fallback: '+${conv.waId}', bold: hasUnread),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (conv.lastMessageAt != null)
            Text(
              WaFormat.listTime(conv.lastMessageAt!),
              style: TextStyle(
                fontSize: 12,
                color: hasUnread ? AppColors.whatsapp : AppColors.textHint,
                fontWeight: hasUnread ? FontWeight.w700 : FontWeight.normal,
              ),
            ),
          const SizedBox(height: 6),
          if (hasUnread)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              constraints: const BoxConstraints(minWidth: 20),
              decoration: const BoxDecoration(color: AppColors.whatsapp, shape: BoxShape.circle),
              child: Text(
                '${conv.unreadCount}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
              ),
            )
          else
            const SizedBox(height: 20),
        ],
      ),
    );
  }
}
