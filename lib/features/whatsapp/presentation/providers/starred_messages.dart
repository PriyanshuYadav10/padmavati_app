import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/app_providers.dart';
import '../../domain/wa_message.dart';

/// A lightweight, on-device snapshot of a starred message. We keep enough to
/// render the Starred list and jump back to the chat, since the WhatsApp Cloud
/// API has no "fetch message by id" endpoint to rebuild it from just an id.
class StarredMessage {
  const StarredMessage({
    required this.id,
    required this.conversationId,
    required this.conversationName,
    required this.preview,
    required this.isOutbound,
    required this.timestamp,
    this.mediaUrl,
  });

  final int id;
  final int conversationId;
  final String conversationName;
  final String preview;
  final bool isOutbound;
  final DateTime timestamp;
  final String? mediaUrl;

  Map<String, dynamic> toJson() => {
        'id': id,
        'conversationId': conversationId,
        'conversationName': conversationName,
        'preview': preview,
        'isOutbound': isOutbound,
        'timestamp': timestamp.toIso8601String(),
        'mediaUrl': mediaUrl,
      };

  factory StarredMessage.fromJson(Map<String, dynamic> j) => StarredMessage(
        id: j['id'] as int,
        conversationId: (j['conversationId'] as num?)?.toInt() ?? 0,
        conversationName: j['conversationName']?.toString() ?? '',
        preview: j['preview']?.toString() ?? '',
        isOutbound: j['isOutbound'] == true,
        timestamp: DateTime.tryParse(j['timestamp']?.toString() ?? '') ?? DateTime.now(),
        mediaUrl: j['mediaUrl']?.toString(),
      );

  factory StarredMessage.fromMessage(WaMessage m, String conversationName) =>
      StarredMessage(
        id: m.id,
        conversationId: m.conversationId,
        conversationName: conversationName,
        preview: _previewOf(m),
        isOutbound: m.isOutbound,
        timestamp: m.timestamp,
        mediaUrl: m.media?.url,
      );

  static String _previewOf(WaMessage m) {
    final body = (m.body ?? '').trim();
    if (body.isNotEmpty) return body;
    if (m.isImage) return 'Photo';
    if (m.isVideo) return 'Video';
    if (m.isAudio) return 'Voice message';
    if (m.isDocument) return 'Document';
    return 'Message';
  }
}

class StarredMessagesNotifier extends Notifier<List<StarredMessage>> {
  static const _key = 'wa_starred_messages';

  @override
  List<StarredMessage> build() {
    final raw = ref.read(localStorageProvider).getStringList(_key);
    return raw
        .map((s) {
          try {
            return StarredMessage.fromJson(jsonDecode(s) as Map<String, dynamic>);
          } catch (_) {
            return null;
          }
        })
        .whereType<StarredMessage>()
        .toList()
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
  }

  void _persist(List<StarredMessage> list) {
    ref
        .read(localStorageProvider)
        .setStringList(_key, list.map((s) => jsonEncode(s.toJson())).toList());
    state = list;
  }

  /// Star (or refresh) a batch of messages from one conversation.
  void addAll(Iterable<WaMessage> msgs, String conversationName) {
    final byId = {for (final s in state) s.id: s};
    for (final m in msgs) {
      byId[m.id] = StarredMessage.fromMessage(m, conversationName);
    }
    _persist(byId.values.toList()..sort((a, b) => b.timestamp.compareTo(a.timestamp)));
  }

  void remove(int id) => _persist(state.where((s) => s.id != id).toList());

  bool contains(int id) => state.any((s) => s.id == id);
}

final starredMessagesProvider =
    NotifierProvider<StarredMessagesNotifier, List<StarredMessage>>(
        StarredMessagesNotifier.new);
