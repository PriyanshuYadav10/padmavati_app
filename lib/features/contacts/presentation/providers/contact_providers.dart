import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/app_providers.dart';
import '../../../../shared/models/contact.dart';
import '../../data/contact_repository.dart';

/// Loads and mutates the contact list. Mutations update local state optimistically
/// after the server confirms, avoiding a full refetch on every change.
class ContactsNotifier extends AsyncNotifier<List<Contact>> {
  ContactRepository get _repo => ref.read(contactRepositoryProvider);

  @override
  Future<List<Contact>> build() => _repo.getContacts();

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_repo.getContacts);
  }

  Future<Contact> add(Contact contact) async {
    final created = await _repo.createContact(contact);
    state = AsyncData([created, ...(state.value ?? <Contact>[])]);
    return created;
  }

  Future<Contact> edit(String id, Contact contact) async {
    final updated = await _repo.updateContact(id, contact);
    final list = <Contact>[...(state.value ?? <Contact>[])];
    final idx = list.indexWhere((v) => v.id == id);
    if (idx != -1) list[idx] = updated;
    state = AsyncData(list);
    return updated;
  }

  Future<void> remove(String id) async {
    await _repo.deleteContact(id);
    final list = <Contact>[...(state.value ?? <Contact>[])]..removeWhere((v) => v.id == id);
    state = AsyncData(list);
  }
}

final contactsProvider =
    AsyncNotifierProvider<ContactsNotifier, List<Contact>>(ContactsNotifier.new);

/// Live search text. Filtering is done client-side for instant results.
final searchQueryProvider = StateProvider<String>((ref) => '');

/// Optional A–Z filter on the contact name's first letter (null = All).
final letterFilterProvider = StateProvider<String?>((ref) => null);

/// Contacts filtered by the current search query and the A–Z letter filter.
final filteredContactsProvider = Provider<List<Contact>>((ref) {
  final query = ref.watch(searchQueryProvider).trim().toLowerCase();
  final letter = ref.watch(letterFilterProvider);
  var list = ref.watch(contactsProvider).value ?? const <Contact>[];
  if (query.isNotEmpty) {
    list = list.where((v) => v.searchHaystack.contains(query)).toList();
  }
  if (letter != null) {
    list = list.where((v) {
      final n = v.name.trim();
      return n.isNotEmpty && n[0].toUpperCase() == letter;
    }).toList();
  }
  return list;
});

/// Multi-selection of contact ids for batch WhatsApp messaging.
class SelectionNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => <String>{};

  void toggle(String id) {
    final next = {...state};
    next.contains(id) ? next.remove(id) : next.add(id);
    state = next;
  }

  void selectAll(Iterable<String> ids) => state = {...ids};

  void clear() => state = <String>{};

  bool isSelected(String id) => state.contains(id);
}

final selectionProvider =
    NotifierProvider<SelectionNotifier, Set<String>>(SelectionNotifier.new);

/// Whether the UI is in multi-select mode.
final selectionModeProvider = Provider<bool>((ref) => ref.watch(selectionProvider).isNotEmpty);
