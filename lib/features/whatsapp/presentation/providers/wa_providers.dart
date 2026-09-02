import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/app_providers.dart';
import '../../data/wa_repository.dart';
import '../../domain/wa_conversation.dart';
import '../../domain/wa_message.dart';
import '../../domain/wa_template.dart';

/* -------------------------------------------------------------------------- */
/*  Conversations list                                                        */
/* -------------------------------------------------------------------------- */

class ConversationsNotifier extends AsyncNotifier<List<WaConversation>> {
  WaRepository get _repo => ref.read(waRepositoryProvider);

  @override
  Future<List<WaConversation>> build() => _repo.getConversations();

  Future<void> refresh() async {
    // Silent refresh — don't flash a spinner over the existing list.
    final next = await AsyncValue.guard(_repo.getConversations);
    if (next.hasValue) state = next;
  }

  /// Delete a chat (optimistically remove it from the list).
  Future<void> remove(int id) async {
    await _repo.deleteConversation(id);
    final list = [...(state.value ?? const <WaConversation>[])]
      ..removeWhere((c) => c.id == id);
    state = AsyncData(list);
  }

  /// Delete several chats; returns how many were removed successfully.
  Future<int> removeMany(Iterable<int> ids) async {
    final done = <int>[];
    for (final id in ids.toSet()) {
      try {
        await _repo.deleteConversation(id);
        done.add(id);
      } catch (_) {
        // skip the ones that fail; report the rest
      }
    }
    if (done.isNotEmpty) {
      final list = [...(state.value ?? const <WaConversation>[])]
        ..removeWhere((c) => done.contains(c.id));
      state = AsyncData(list);
    }
    return done.length;
  }

  int get totalUnread =>
      (state.value ?? const []).fold(0, (sum, c) => sum + c.unreadCount);
}

final conversationsProvider =
    AsyncNotifierProvider<ConversationsNotifier, List<WaConversation>>(
        ConversationsNotifier.new);

/// Total unread across all chats (for the nav badge).
final unreadCountProvider = Provider<int>((ref) {
  final list = ref.watch(conversationsProvider).value ?? const [];
  return list.fold(0, (sum, c) => sum + c.unreadCount);
});

/* -------------------------------------------------------------------------- */
/*  A single chat thread (messages + live polling)                            */
/* -------------------------------------------------------------------------- */

class ChatState {
  const ChatState({this.messages = const [], this.conversation, this.sending = false});
  final List<WaMessage> messages;
  final WaConversation? conversation;
  final bool sending;

  ChatState copyWith({
    List<WaMessage>? messages,
    WaConversation? conversation,
    bool? sending,
  }) =>
      ChatState(
        messages: messages ?? this.messages,
        conversation: conversation ?? this.conversation,
        sending: sending ?? this.sending,
      );

  bool get canSendFreeform => conversation?.withinWindow ?? false;
}

class ChatNotifier extends AutoDisposeFamilyAsyncNotifier<ChatState, int> {
  Timer? _timer;
  int _maxId = 0;
  bool _disposed = false;

  WaRepository get _repo => ref.read(waRepositoryProvider);

  @override
  Future<ChatState> build(int conversationId) async {
    ref.onDispose(() {
      _timer?.cancel();
      _disposed = true;
    });
    final page = await _repo.getMessages(conversationId);
    _maxId = page.messages.fold<int>(0, (mx, m) => m.id > mx ? m.id : mx);
    _markReadSilently(conversationId);
    _startPolling(conversationId);
    return ChatState(messages: page.messages, conversation: page.conversation);
  }

  void _startPolling(int conversationId) {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 3), (_) => _poll(conversationId));
  }

  Future<void> _poll(int conversationId) async {
    final cur = state.value;
    if (cur == null || _disposed) return;
    try {
      final page = await _repo.getMessages(conversationId, after: _maxId);
      if (_disposed) return;
      if (page.messages.isEmpty) {
        // Only rebuild if the window/unread actually changed — otherwise an idle
        // poll every 3s would needlessly rebuild the whole thread (keeps it smooth).
        final pc = page.conversation;
        if (pc != null &&
            (pc.withinWindow != cur.conversation?.withinWindow ||
                pc.unreadCount != cur.conversation?.unreadCount)) {
          state = AsyncData(cur.copyWith(conversation: pc));
        }
        return;
      }
      final hasInbound = page.messages.any((m) => !m.isOutbound);
      _upsert(page.messages, conversation: page.conversation);
      if (hasInbound) {
        _markReadSilently(conversationId);
        ref.read(conversationsProvider.notifier).refresh();
      }
    } catch (_) {
      // transient network blip — the next tick retries
    }
  }

  void _markReadSilently(int conversationId) {
    _repo.markRead(conversationId).catchError((_) {});
  }

  /// Insert-or-update messages by id — keeps the thread sorted with no
  /// duplicates, and lets a re-fetch replace an incomplete message in place.
  void _upsert(List<WaMessage> incoming,
      {WaConversation? conversation, bool clearSending = false}) {
    if (_disposed) return;
    final cur = state.value ?? const ChatState();
    final byId = <int, WaMessage>{for (final m in cur.messages) m.id: m};
    for (final m in incoming) {
      byId[m.id] = m;
      if (m.id > _maxId) _maxId = m.id;
    }
    final merged = byId.values.toList()..sort((a, b) => a.id.compareTo(b.id));
    state = AsyncData(cur.copyWith(
      messages: merged,
      conversation: conversation ?? cur.conversation,
      sending: clearSending ? false : cur.sending,
    ));
  }

  void _append(WaMessage msg) {
    _upsert([msg], clearSending: true);
    ref.read(conversationsProvider.notifier).refresh();
  }

  /// The immediate media-send response often omits the processed file URL, so
  /// the bubble would render blank until the chat is reopened. Refetch the
  /// message (retrying briefly) until its media URL is present.
  Future<void> _reconcileMedia(int msgId, int conversationId) async {
    for (var attempt = 0; attempt < 4; attempt++) {
      if (_disposed) return;
      try {
        final page = await _repo.getMessages(conversationId, after: msgId - 1);
        if (page.messages.isNotEmpty) {
          _upsert(page.messages, conversation: page.conversation);
        }
      } catch (_) {/* transient — retry */}
      if (_disposed) return;
      final m = _messageById(msgId);
      // Documents render without a URL check; others need the URL to show.
      if (m == null || m.type == 'document' || m.media?.url != null) return;
      await Future<void>.delayed(const Duration(milliseconds: 700));
    }
  }

  WaMessage? _messageById(int id) {
    for (final m in state.value?.messages ?? const <WaMessage>[]) {
      if (m.id == id) return m;
    }
    return null;
  }

  Future<void> sendText(String text) async {
    final id = arg;
    _setSending(true);
    try {
      final msg = await _repo.sendText(conversationId: id, text: text);
      _append(msg);
    } catch (e) {
      _setSending(false);
      rethrow;
    }
  }

  Future<void> sendImage(String filePath, {String caption = ''}) =>
      _sendMedia(filePath, 'image', caption: caption);

  Future<void> sendVideo(String filePath, {String caption = ''}) =>
      _sendMedia(filePath, 'video', caption: caption);

  Future<void> sendAudio(String filePath, {String? filename}) =>
      _sendMedia(filePath, 'audio', filename: filename);

  Future<void> sendDocument(String filePath, {String caption = '', String? filename}) =>
      _sendMedia(filePath, 'document', caption: caption, filename: filename);

  Future<void> _sendMedia(String filePath, String type,
      {String caption = '', String? filename}) async {
    final id = arg;
    _setSending(true);
    try {
      final msg = await _repo.sendMediaFile(
        conversationId: id,
        filePath: filePath,
        type: type,
        caption: caption,
        filename: filename,
      );
      _append(msg);
      // Fill in the processed media URL in the background so the send returns
      // immediately (the bubble populates a moment later).
      unawaited(_reconcileMedia(msg.id, id));
    } catch (e) {
      _setSending(false);
      rethrow;
    }
  }

  void _setSending(bool v) {
    if (_disposed) return;
    final cur = state.value;
    if (cur != null) state = AsyncData(cur.copyWith(sending: v));
  }
}

final chatProvider =
    AsyncNotifierProvider.autoDispose.family<ChatNotifier, ChatState, int>(
        ChatNotifier.new);

/* -------------------------------------------------------------------------- */
/*  Gallery (all image messages) + templates                                  */
/* -------------------------------------------------------------------------- */

class GalleryNotifier extends AsyncNotifier<List<WaMessage>> {
  WaRepository get _repo => ref.read(waRepositoryProvider);

  @override
  Future<List<WaMessage>> build() => _repo.getGallery();

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_repo.getGallery);
  }
}

final galleryProvider =
    AsyncNotifierProvider<GalleryNotifier, List<WaMessage>>(GalleryNotifier.new);

final templatesProvider = FutureProvider.autoDispose<List<WaTemplate>>((ref) {
  return ref.read(waRepositoryProvider).getTemplates();
});
