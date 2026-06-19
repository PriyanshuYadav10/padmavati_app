import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/app_providers.dart';
import '../../../../shared/models/vendor.dart';
import '../../data/vendor_repository.dart';

/// Loads and mutates the vendor list. Mutations update local state optimistically
/// after the server confirms, avoiding a full refetch on every change.
class VendorsNotifier extends AsyncNotifier<List<Vendor>> {
  VendorRepository get _repo => ref.read(vendorRepositoryProvider);

  @override
  Future<List<Vendor>> build() => _repo.getVendors();

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_repo.getVendors);
  }

  Future<Vendor> add(Vendor vendor) async {
    final created = await _repo.createVendor(vendor);
    state = AsyncData([created, ...(state.value ?? <Vendor>[])]);
    return created;
  }

  Future<Vendor> edit(String id, Vendor vendor) async {
    final updated = await _repo.updateVendor(id, vendor);
    final list = <Vendor>[...(state.value ?? <Vendor>[])];
    final idx = list.indexWhere((v) => v.id == id);
    if (idx != -1) list[idx] = updated;
    state = AsyncData(list);
    return updated;
  }

  Future<void> remove(String id) async {
    await _repo.deleteVendor(id);
    final list = <Vendor>[...(state.value ?? <Vendor>[])]..removeWhere((v) => v.id == id);
    state = AsyncData(list);
  }
}

final vendorsProvider =
    AsyncNotifierProvider<VendorsNotifier, List<Vendor>>(VendorsNotifier.new);

/// Live search text. Filtering is done client-side for instant results.
final searchQueryProvider = StateProvider<String>((ref) => '');

/// Vendors filtered by the current search query (matches every stored field).
final filteredVendorsProvider = Provider<List<Vendor>>((ref) {
  final query = ref.watch(searchQueryProvider).trim().toLowerCase();
  final vendors = ref.watch(vendorsProvider).value ?? const [];
  if (query.isEmpty) return vendors;
  return vendors.where((v) => v.searchHaystack.contains(query)).toList();
});

/// Multi-selection of vendor ids for batch WhatsApp messaging.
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
