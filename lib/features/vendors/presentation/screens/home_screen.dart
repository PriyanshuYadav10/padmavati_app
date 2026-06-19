import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/models/vendor.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/padmavati_logo.dart';
import '../../../settings/presentation/screens/settings_screen.dart';
import '../providers/vendor_providers.dart';
import '../widgets/vendor_card.dart';
import '../widgets/whatsapp_compose_sheet.dart';
import 'add_edit_vendor_screen.dart';

/// Main screen: brand header + search + vendor listing with multi-select and
/// batch WhatsApp messaging.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _confirmDelete(Vendor vendor) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Vendor'),
        content: Text('Remove "${vendor.name}"? This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(vendorsProvider.notifier).remove(vendor.id!);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Vendor deleted')));
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: AppColors.error),
        );
      }
    }
  }

  void _openAddEdit([Vendor? vendor]) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => AddEditVendorScreen(vendor: vendor)),
    );
  }

  void _sendWhatsApp() {
    final selectedIds = ref.read(selectionProvider);
    final all = ref.read(vendorsProvider).value ?? [];
    final recipients = all.where((v) => selectedIds.contains(v.id)).toList();
    if (recipients.isEmpty) return;
    WhatsAppComposeSheet.show(context, recipients);
  }

  @override
  Widget build(BuildContext context) {
    final vendorsAsync = ref.watch(vendorsProvider);
    final filtered = ref.watch(filteredVendorsProvider);
    final selection = ref.watch(selectionProvider);
    final selectionMode = selection.isNotEmpty;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _Header(
              searchController: _searchController,
              onSearch: (q) => ref.read(searchQueryProvider.notifier).state = q,
              onSettings: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              ),
            ),
            if (selectionMode)
              _SelectionBar(
                count: selection.length,
                onClear: () => ref.read(selectionProvider.notifier).clear(),
                onSelectAll: () => ref
                    .read(selectionProvider.notifier)
                    .selectAll(filtered.map((v) => v.id!).where((e) => e.isNotEmpty)),
              ),
            Expanded(
              child: vendorsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => EmptyState(
                  icon: Icons.cloud_off_rounded,
                  title: 'Could not load vendors',
                  message: e is ApiException ? e.message : 'Please check your connection and the API URL.',
                  action: OutlinedButton.icon(
                    onPressed: () => ref.read(vendorsProvider.notifier).refresh(),
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Retry'),
                  ),
                ),
                data: (_) {
                  if (filtered.isEmpty) {
                    final searching = _searchController.text.isNotEmpty;
                    return EmptyState(
                      icon: searching ? Icons.search_off_rounded : Icons.storefront_outlined,
                      title: searching ? 'No matching vendors' : 'No vendors yet',
                      message: searching
                          ? 'Try a different name, phone, city or location.'
                          : 'Tap the + button to add your first vendor.',
                    );
                  }
                  return RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: () => ref.read(vendorsProvider.notifier).refresh(),
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (_, i) {
                        final vendor = filtered[i];
                        final selected = selection.contains(vendor.id);
                        return VendorCard(
                          vendor: vendor,
                          selected: selected,
                          selectionMode: selectionMode,
                          onTap: () {
                            if (selectionMode) {
                              ref.read(selectionProvider.notifier).toggle(vendor.id!);
                            } else {
                              _openAddEdit(vendor);
                            }
                          },
                          onLongPress: () => ref.read(selectionProvider.notifier).toggle(vendor.id!),
                          onEdit: () => _openAddEdit(vendor),
                          onDelete: () => _confirmDelete(vendor),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: selectionMode
          ? FloatingActionButton.extended(
              onPressed: _sendWhatsApp,
              backgroundColor: AppColors.whatsapp,
              icon: const Icon(Icons.chat_rounded),
              label: Text('Send WhatsApp (${selection.length})'),
            )
          : FloatingActionButton(
              onPressed: () => _openAddEdit(),
              child: const Icon(Icons.add_rounded),
            ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.searchController,
    required this.onSearch,
    required this.onSettings,
  });

  final TextEditingController searchController;
  final ValueChanged<String> onSearch;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Column(
        children: [
          Row(
            children: [
              const LotusMark(size: 38),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Padmavati Bangles',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(color: AppColors.primary),
                    ),
                    Text('Vendors', style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
              IconButton(
                onPressed: onSettings,
                icon: const Icon(Icons.settings_rounded, color: AppColors.textSecondary),
                tooltip: 'Settings',
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: searchController,
            onChanged: onSearch,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Search by name, phone, city, location...',
              prefixIcon: const Icon(Icons.search_rounded, color: AppColors.textHint),
              suffixIcon: searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close_rounded, color: AppColors.textHint),
                      onPressed: () {
                        searchController.clear();
                        onSearch('');
                      },
                    )
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}

class _SelectionBar extends StatelessWidget {
  const _SelectionBar({required this.count, required this.onClear, required this.onSelectAll});

  final int count;
  final VoidCallback onClear;
  final VoidCallback onSelectAll;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.surfaceTint,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          IconButton(onPressed: onClear, icon: const Icon(Icons.close_rounded)),
          Text('$count selected', style: Theme.of(context).textTheme.titleMedium),
          const Spacer(),
          TextButton.icon(
            onPressed: onSelectAll,
            icon: const Icon(Icons.done_all_rounded, size: 18),
            label: const Text('Select all'),
          ),
        ],
      ),
    );
  }
}
