import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/app_providers.dart';

/// Locally-stored per-message flags (starred / deleted-for-me). WhatsApp Cloud
/// API can't delete on the customer's device or sync stars, so these are kept
/// on-device via SharedPreferences.
class MessageFlagsState {
  const MessageFlagsState({this.starred = const {}, this.deleted = const {}});
  final Set<int> starred;
  final Set<int> deleted;
}

class MessageFlagsNotifier extends Notifier<MessageFlagsState> {
  static const _kStar = 'wa_starred_ids';
  static const _kDel = 'wa_deleted_ids';

  @override
  MessageFlagsState build() {
    final s = ref.read(localStorageProvider);
    return MessageFlagsState(
      starred: _load(s.getStringList(_kStar)),
      deleted: _load(s.getStringList(_kDel)),
    );
  }

  Set<int> _load(List<String> raw) =>
      raw.map(int.tryParse).whereType<int>().toSet();

  void toggleStar(int id) {
    final next = {...state.starred};
    next.contains(id) ? next.remove(id) : next.add(id);
    ref.read(localStorageProvider).setStringList(_kStar, next.map((e) => '$e').toList());
    state = MessageFlagsState(starred: next, deleted: state.deleted);
  }

  void deleteForMe(int id) => deleteManyForMe([id]);

  /// Delete-for-me a batch of messages in one write.
  void deleteManyForMe(Iterable<int> ids) {
    final next = {...state.deleted}..addAll(ids);
    ref.read(localStorageProvider).setStringList(_kDel, next.map((e) => '$e').toList());
    state = MessageFlagsState(starred: state.starred, deleted: next);
  }

  /// Star a batch of messages in one write.
  void starMany(Iterable<int> ids) {
    final next = {...state.starred}..addAll(ids);
    ref.read(localStorageProvider).setStringList(_kStar, next.map((e) => '$e').toList());
    state = MessageFlagsState(starred: next, deleted: state.deleted);
  }

  bool isStarred(int id) => state.starred.contains(id);
}

final messageFlagsProvider =
    NotifierProvider<MessageFlagsNotifier, MessageFlagsState>(MessageFlagsNotifier.new);
