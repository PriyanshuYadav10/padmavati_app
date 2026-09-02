import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/app_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/wa_conversation.dart';
import '../../domain/wa_message.dart';
import '../../domain/wa_template.dart';
import '../providers/message_flags.dart';
import '../providers/starred_messages.dart';
import '../providers/wa_providers.dart';
import '../wa_format.dart';
import '../widgets/chat_background.dart';
import '../widgets/chat_composer.dart';
import '../widgets/chat_recipient_picker.dart';
import '../widgets/message_bubble.dart';
import 'template_compose_screen.dart';

/// A single WhatsApp conversation: message history + composer, live-polled.
///
/// The message list is a bottom-anchored reversed list (like WhatsApp): the
/// newest message is pinned at the bottom. A floating date pill appears while
/// scrolling, and a scroll-to-bottom button appears once you scroll up.
class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key, required this.conversation});

  final WaConversation conversation;

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _scroll = ScrollController();
  final _listKey = GlobalKey();

  /// Day-separator anchors (rebuilt each frame) used to derive the floating date.
  final List<({GlobalKey key, String label})> _seps = [];

  bool _showJump = false;
  bool _showDate = false;
  String _dateLabel = '';
  Timer? _hideDate;
  bool _sendingTemplate = false;
  final _selected = <int>{}; // message ids in multi-select mode

  bool get _selecting => _selected.isNotEmpty;

  // Call-connect templates sent one-tap from the app bar.
  static const String _videoCallTemplate = 'video_call_connect_v2';
  static const String _voiceCallTemplate = 'voice_call_connect_v2';

  int get _id => widget.conversation.id;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _hideDate?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final jump = _scroll.offset > 240; // reverse list: >0 means scrolled up
    final label = _computeTopDate() ?? _dateLabel;
    if (jump != _showJump || label != _dateLabel || !_showDate) {
      setState(() {
        _showJump = jump;
        _dateLabel = label;
        _showDate = true;
      });
    }
    _hideDate?.cancel();
    _hideDate = Timer(const Duration(milliseconds: 1200), () {
      if (mounted) setState(() => _showDate = false);
    });
  }

  /// The day label of the message currently at the top of the viewport,
  /// found from the day-separator render positions.
  String? _computeTopDate() {
    final listBox = _listKey.currentContext?.findRenderObject();
    if (listBox is! RenderBox) return null;
    String? aboveLabel;
    double aboveDy = double.negativeInfinity;
    String? nearestLabel;
    double nearestDy = double.infinity;
    for (final s in _seps) {
      final ctx = s.key.currentContext;
      if (ctx == null) continue;
      final box = ctx.findRenderObject();
      if (box is! RenderBox) continue;
      final dy = box.localToGlobal(Offset.zero, ancestor: listBox).dy;
      if (dy <= 12 && dy > aboveDy) {
        aboveDy = dy;
        aboveLabel = s.label;
      }
      if (dy < nearestDy) {
        nearestDy = dy;
        nearestLabel = s.label;
      }
    }
    return aboveLabel ?? nearestLabel;
  }

  void _openTemplate(WaConversation conv) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TemplateComposeScreen(
          recipients: [conv.waId],
          title: 'Template to ${conv.displayName}',
        ),
      ),
    );
  }


  /// Sends a call-connect template straight to this chat's recipient.
  Future<void> _sendCallTemplate(String name, String label) async {
    if (_sendingTemplate) return;
    setState(() => _sendingTemplate = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final loaded = ref.read(templatesProvider).value ?? const <WaTemplate>[];
      final template = loaded.firstWhere(
        (t) => t.name == name,
        orElse: () => WaTemplate(name: name, language: 'en', status: 'APPROVED'),
      );
      final results = await ref.read(waRepositoryProvider).sendBulk(
        to: [widget.conversation.waId],
        template: {'name': template.name, 'language': template.language},
      );
      // Polling on chatProvider will surface the outbound message shortly.
      ref.read(conversationsProvider.notifier).refresh();
      if (!mounted) return;
      final failed = results.where((r) => !r.ok).toList();
      messenger.showSnackBar(
        SnackBar(
          content: Text(failed.isEmpty
              ? '$label invite sent'
              : 'Failed: ${failed.first.error ?? 'error'}'),
          backgroundColor: failed.isEmpty ? AppColors.success : AppColors.error,
        ),
      );
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text('$e'), backgroundColor: AppColors.error),
        );
      }
    } finally {
      if (mounted) setState(() => _sendingTemplate = false);
    }
  }

  void _toggleSelect(WaMessage msg) {
    setState(() {
      _selected.contains(msg.id) ? _selected.remove(msg.id) : _selected.add(msg.id);
    });
  }

  void _clearSelection() => setState(_selected.clear);

  /// The selected messages, resolved against the current thread.
  List<WaMessage> _selectedMessages() {
    final msgs = ref.read(chatProvider(_id)).value?.messages ?? const <WaMessage>[];
    return msgs.where((m) => _selected.contains(m.id)).toList();
  }

  /// True if any selected message is a template that can't be forwarded — one
  /// with {{n}} fields or a media header (the original values aren't stored).
  bool _hasUnforwardableTemplate() {
    final templates = ref.read(templatesProvider).value ?? const <WaTemplate>[];
    for (final m in _selectedMessages()) {
      if (m.type != 'template') continue;
      final name = _templateName(m.body);
      if (name == null) continue;
      for (final t in templates) {
        if (t.name == name && (t.placeholderCount > 0 || t.hasImageHeader)) {
          return true;
        }
      }
    }
    return false;
  }

  void _copySelected() {
    final text = _selectedMessages()
        .map((m) => m.body ?? '')
        .where((b) => b.trim().isNotEmpty)
        .join('\n');
    if (text.isEmpty) return;
    Clipboard.setData(ClipboardData(text: text));
    _clearSelection();
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Copied')));
  }

  void _starSelected() {
    final msgs = _selectedMessages();
    final starred = ref.read(starredMessagesProvider.notifier);
    final n = _selected.length;
    // Toggle: if every selected message is already starred, un-star them all;
    // otherwise star them. This is the single source of truth for star state.
    final allStarred = msgs.isNotEmpty && msgs.every((m) => starred.contains(m.id));
    if (allStarred) {
      for (final m in msgs) {
        starred.remove(m.id);
      }
    } else {
      final convName =
          (ref.read(chatProvider(_id)).value?.conversation ?? widget.conversation)
              .displayName;
      starred.addAll(msgs, convName);
    }
    _clearSelection();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(allStarred ? 'Unstarred $n' : 'Starred $n message(s)')),
    );
  }

  void _deleteSelected() {
    final n = _selected.length;
    ref.read(messageFlagsProvider.notifier).deleteManyForMe(_selected);
    _clearSelection();
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Deleted $n message(s) for me')));
  }

  static final _templateRe = RegExp(r'\[template:\s*([^\]]+)\]');

  /// Extract a template name from a stored template message body, e.g.
  /// "[template: order_confirmation_padmavati]" -> "order_confirmation_padmavati".
  String? _templateName(String? body) {
    if (body == null) return null;
    return _templateRe.firstMatch(body)?.group(1)?.trim();
  }

  /// Forward the selected messages to one or more chats. Handles every type:
  /// media is re-sent by id, text as text, and templates are re-sent via the
  /// template API (so they work even outside the 24-hour window).
  Future<void> _forwardSelected() async {
    final msgs = _selectedMessages();
    if (msgs.isEmpty) return;
    final targets = await ChatRecipientPicker.show(context, title: 'Forward to');
    if (targets == null || targets.isEmpty || !mounted) return;
    final repo = ref.read(waRepositoryProvider);
    final loadedTemplates = ref.read(templatesProvider).value ?? const <WaTemplate>[];
    final messenger = ScaffoldMessenger.of(context);
    var ok = 0;
    var failed = 0;
    String? firstError;
    for (final t in targets) {
      for (final msg in msgs) {
        try {
          if (msg.type == 'template') {
            final name = _templateName(msg.body);
            if (name == null) {
              failed++;
              firstError ??= 'Unknown template';
              continue;
            }
            final tpl = loadedTemplates.firstWhere(
              (x) => x.name == name,
              orElse: () => WaTemplate(name: name, language: 'en', status: 'APPROVED'),
            );
            // Only simple templates can be forwarded. Ones with {{n}} fields (or
            // a media header) can't be re-sent because the original values
            // aren't stored with the message — skip them.
            if (tpl.placeholderCount > 0 || tpl.hasImageHeader) {
              failed++;
              firstError ??= 'Templates with fields can’t be forwarded';
              continue;
            }
            final results = await repo.sendBulk(
              to: [t.waId],
              template: {'name': tpl.name, 'language': tpl.language},
            );
            if (results.any((r) => r.ok)) {
              ok++;
            } else {
              failed++;
              firstError ??=
                  results.where((r) => !r.ok).map((r) => r.error).firstWhere(
                        (e) => e != null && e.isNotEmpty,
                        orElse: () => 'Template send failed',
                      );
            }
          } else if (msg.media != null) {
            // Audio/voice messages can't carry a caption on WhatsApp.
            await repo.sendMediaReuse(
              conversationId: t.id,
              reuseMediaId: msg.media!.id,
              caption: msg.isAudio ? '' : (msg.body ?? ''),
            );
            ok++;
          } else if ((msg.body ?? '').trim().isNotEmpty) {
            await repo.sendText(conversationId: t.id, text: msg.body!);
            ok++;
          } else {
            // A media message whose file hasn't finished processing yet.
            failed++;
            firstError ??= 'Message not ready to forward';
          }
        } catch (e) {
          failed++;
          firstError ??= '$e';
        }
      }
    }
    ref.read(conversationsProvider.notifier).refresh();
    // Keep the gallery in sync when media was forwarded.
    if (ok > 0 && msgs.any((m) => m.isMedia)) {
      ref.read(galleryProvider.notifier).refresh();
    }
    if (!mounted) return;
    _clearSelection();
    messenger.showSnackBar(SnackBar(
      content: Text(failed == 0
          ? 'Forwarded $ok message(s)'
          : 'Forwarded $ok • $failed failed — ${firstError ?? 'error'}'),
      backgroundColor: failed == 0 ? null : AppColors.error,
      duration: failed == 0 ? const Duration(seconds: 2) : const Duration(seconds: 5),
    ));
  }

  void _jumpToBottom() {
    if (_scroll.hasClients) {
      _scroll.animateTo(0, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
    }
  }

  @override
  Widget build(BuildContext context) {
    final chatAsync = ref.watch(chatProvider(_id));
    final conv = chatAsync.value?.conversation ?? widget.conversation;

    final hasText =
        _selectedMessages().any((m) => (m.body ?? '').trim().isNotEmpty);
    final blockForward = _hasUnforwardableTemplate();

    return PopScope(
      canPop: !_selecting,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _clearSelection();
      },
      child: Scaffold(
      backgroundColor: const Color(0xFFECE5DD), // WhatsApp chat paper
      appBar: _selecting
          ? AppBar(
              leading: IconButton(
                icon: const Icon(Icons.close_rounded),
                onPressed: _clearSelection,
              ),
              title: Text('${_selected.length} selected'),
              actions: [
                if (hasText)
                  IconButton(
                    tooltip: 'Copy',
                    icon: const Icon(Icons.copy_rounded),
                    onPressed: _copySelected,
                  ),
                IconButton(
                  tooltip: 'Star',
                  icon: const Icon(Icons.star_rounded),
                  onPressed: _starSelected,
                ),
                IconButton(
                  tooltip: blockForward
                      ? 'Templates with fields can’t be forwarded'
                      : 'Forward',
                  icon: const Icon(Icons.forward_rounded),
                  onPressed: blockForward ? null : _forwardSelected,
                ),
                IconButton(
                  tooltip: 'Delete for me',
                  icon: const Icon(Icons.delete_outline_rounded),
                  onPressed: _deleteSelected,
                ),
                const SizedBox(width: 4),
              ],
            )
          : AppBar(
              titleSpacing: 0,
              title: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: AppColors.accentFor(conv.displayName),
                    radius: 18,
                    child: Text(
                      conv.displayName.isNotEmpty ? conv.displayName[0].toUpperCase() : '?',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(conv.displayName,
                            style: const TextStyle(fontSize: 16), overflow: TextOverflow.ellipsis),
                        Text('+${conv.waId}',
                            style: const TextStyle(fontSize: 12, color: Colors.white70)),
                      ],
                    ),
                  ),
                ],
              ),
              actions: [
                IconButton(
                  tooltip: 'Send video call invite',
                  icon: const Icon(Icons.videocam_rounded),
                  onPressed: _sendingTemplate
                      ? null
                      : () => _sendCallTemplate(_videoCallTemplate, 'Video call'),
                ),
                IconButton(
                  tooltip: 'Send voice call invite',
                  icon: const Icon(Icons.call_rounded),
                  onPressed: _sendingTemplate
                      ? null
                      : () => _sendCallTemplate(_voiceCallTemplate, 'Voice call'),
                ),
                const SizedBox(width: 4),
              ],
            ),
      body: Stack(
        children: [
          const Positioned.fill(child: ChatDoodleBackground()),
          Column(
            children: [
              Expanded(
                child: chatAsync.when(
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text('Could not load chat.\n$e', textAlign: TextAlign.center),
                    ),
                  ),
                  data: (state) {
                    final flags = ref.watch(messageFlagsProvider);
                    final starredIds =
                        ref.watch(starredMessagesProvider).map((s) => s.id).toSet();
                    final messages =
                        state.messages.where((m) => !flags.deleted.contains(m.id)).toList();
                    if (messages.isEmpty) {
                      return const Center(
                        child: Text('No messages yet. Say hello 👋',
                            style: TextStyle(color: AppColors.textSecondary)),
                      );
                    }
                    _seps.clear();
                    return Stack(
                      children: [
                        ListView.builder(
                          key: _listKey,
                          controller: _scroll,
                          reverse: true, // newest anchored at the bottom
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          itemCount: messages.length,
                          itemBuilder: (_, i) {
                            final r = messages.length - 1 - i;
                            final msg = messages[r];
                            final showDay = r == 0 ||
                                !WaFormat.sameDay(messages[r - 1].timestamp, msg.timestamp);
                            final starred = starredIds.contains(msg.id);
                            Widget? separator;
                            if (showDay) {
                              final label = WaFormat.daySeparator(msg.timestamp);
                              final key = GlobalKey();
                              _seps.add((key: key, label: label));
                              separator = KeyedSubtree(key: key, child: _DayChip(label: label));
                            }
                            final isSelected = _selected.contains(msg.id);
                            return Column(
                              children: [
                                if (separator != null) separator,
                                GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: _selecting ? () => _toggleSelect(msg) : null,
                                  onLongPress: () => _toggleSelect(msg),
                                  child: Container(
                                    color: isSelected
                                        ? AppColors.primary.withValues(alpha: 0.18)
                                        : null,
                                    // Absorb the bubble's own taps (media open) while selecting.
                                    child: AbsorbPointer(
                                      absorbing: _selecting,
                                      child: MessageBubble(message: msg, starred: starred),
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                        // Floating date pill (WhatsApp-style) while scrolling.
                        Positioned(
                          top: 8,
                          left: 0,
                          right: 0,
                          child: IgnorePointer(
                            child: AnimatedOpacity(
                              opacity: _showDate && _dateLabel.isNotEmpty ? 1 : 0,
                              duration: const Duration(milliseconds: 200),
                              child: Center(child: _DayChip(label: _dateLabel)),
                            ),
                          ),
                        ),
                        // Scroll-to-bottom button.
                        Positioned(
                          right: 12,
                          bottom: 12,
                          child: AnimatedScale(
                            scale: _showJump ? 1 : 0,
                            duration: const Duration(milliseconds: 180),
                            child: FloatingActionButton.small(
                              heroTag: 'jumpBottom_$_id',
                              backgroundColor: Colors.white,
                              foregroundColor: AppColors.textSecondary,
                              elevation: 3,
                              onPressed: _jumpToBottom,
                              child: const Icon(Icons.keyboard_arrow_down_rounded),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              ChatComposer(
                conversationId: _id,
                canSendFreeform: conv.withinWindow,
                recipientLabel: conv.displayName,
                onSendTemplate: () => _openTemplate(conv),
              ),
            ],
          ),
        ],
      ),
      ),
    );
  }
}

/// The rounded date chip used both inline (between days) and as the floating pill.
class _DayChip extends StatelessWidget {
  const _DayChip({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 3, offset: const Offset(0, 1)),
        ],
      ),
      child: Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
    );
  }
}
