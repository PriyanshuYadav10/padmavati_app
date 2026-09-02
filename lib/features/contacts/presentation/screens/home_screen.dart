import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/models/contact.dart';
import '../../../../shared/widgets/bangle_rings.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/padmavati_logo.dart';
import '../../../whatsapp/presentation/screens/bulk_compose_screen.dart';
import '../../../whatsapp/presentation/screens/starred_messages_screen.dart';
import '../providers/contact_providers.dart';
import '../widgets/contact_card.dart';
import 'add_edit_contact_screen.dart';

/// Main screen: brand header + search + contact listing with multi-select and
/// batch WhatsApp messaging.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _searchController = TextEditingController();
  final _searchFocus = FocusNode();

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  Future<void> _confirmDelete(Contact contact) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Contact'),
        content: Text('Remove "${contact.name}"? This cannot be undone.'),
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
      await ref.read(contactsProvider.notifier).remove(contact.id!);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Contact deleted')));
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: AppColors.error),
        );
      }
    }
  }

  void _openAddEdit([Contact? contact]) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => AddEditContactScreen(contact: contact)),
    );
  }

  void _sendWhatsApp() {
    final selectedIds = ref.read(selectionProvider);
    final all = ref.read(contactsProvider).value ?? [];
    final recipients = all.where((v) => selectedIds.contains(v.id)).toList();
    if (recipients.isEmpty) return;
    ref.read(selectionProvider.notifier).clear();
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => BulkComposeScreen(recipients: recipients)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final contactsAsync = ref.watch(contactsProvider);
    final filtered = ref.watch(filteredContactsProvider);
    final selection = ref.watch(selectionProvider);
    final selectionMode = selection.isNotEmpty;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _Header(
              searchController: _searchController,
              searchFocusNode: _searchFocus,
              onSearch: (q) => ref.read(searchQueryProvider.notifier).state = q,
              selectedCount: selection.length,
              onSendWhatsApp: _sendWhatsApp,
              onStarred: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const StarredMessagesScreen()),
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
            if (!selectionMode && (contactsAsync.value?.isNotEmpty ?? false))
              const _LetterFilter(),
            Expanded(
              child: contactsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => EmptyState(
                  icon: Icons.cloud_off_rounded,
                  title: 'Could not load contacts',
                  message: e is ApiException ? e.message : 'Please check your connection and the API URL.',
                  action: OutlinedButton.icon(
                    onPressed: () => ref.read(contactsProvider.notifier).refresh(),
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Retry'),
                  ),
                ),
                data: (contacts) {
                  if (contacts.isEmpty) {
                    return _SearchPrompt(
                      title: 'No contacts yet',
                      message: 'Tap the + button to add your first contact.',
                      onTap: () => _searchFocus.requestFocus(),
                    );
                  }
                  if (filtered.isEmpty) {
                    return const EmptyState(
                      icon: Icons.search_off_rounded,
                      title: 'No matching contacts',
                      message: 'Try a different name, phone, city or location.',
                    );
                  }
                  return RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: () => ref.read(contactsProvider.notifier).refresh(),
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (_, i) {
                        final contact = filtered[i];
                        final selected = selection.contains(contact.id);
                        return ContactCard(
                          contact: contact,
                          selected: selected,
                          onTap: () {
                            if (selectionMode) {
                              ref.read(selectionProvider.notifier).toggle(contact.id!);
                            } else {
                              _openAddEdit(contact);
                            }
                          },
                          onLongPress: () => ref.read(selectionProvider.notifier).toggle(contact.id!),
                          onToggleSelect: () => ref.read(selectionProvider.notifier).toggle(contact.id!),
                          onEdit: () => _openAddEdit(contact),
                          onDelete: () => _confirmDelete(contact),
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
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.searchController,
    required this.searchFocusNode,
    required this.onSearch,
    required this.selectedCount,
    required this.onSendWhatsApp,
    required this.onStarred,
  });

  final TextEditingController searchController;
  final FocusNode searchFocusNode;
  final ValueChanged<String> onSearch;
  final int selectedCount;
  final VoidCallback onSendWhatsApp;
  final VoidCallback onStarred;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.surfaceTint, AppColors.surface],
        ),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
        child: Stack(
          children: [
            // Faint signature motif tucked into the corner.
            Positioned(
              top: -54,
              right: -44,
              child: SizedBox(
                width: 170,
                height: 170,
                child: BangleRings(opacity: 0.18, strokeWidth: 8),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
              child: Column(
                children: [
                  Row(
                    children: [
                      Image.asset(
                        kPadmavatiLogoAsset,
                        height: 46,
                        fit: BoxFit.contain,
                        filterQuality: FilterQuality.high,
                      ),
                      const Spacer(),
                      // Send WhatsApp action — appears top-right in select mode.
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 260),
                        switchInCurve: Curves.easeOutBack,
                        switchOutCurve: Curves.easeIn,
                        transitionBuilder: (child, anim) => ScaleTransition(
                          scale: anim,
                          child: FadeTransition(opacity: anim, child: child),
                        ),
                        child: selectedCount > 0
                            ? _SendWhatsAppButton(
                                key: ValueKey(selectedCount),
                                count: selectedCount,
                                onPressed: onSendWhatsApp,
                              )
                            : IconButton(
                                key: const ValueKey('starred'),
                                onPressed: onStarred,
                                tooltip: 'Starred messages',
                                icon: const Icon(Icons.star_rounded,
                                    color: AppColors.tertiary, size: 28),
                              ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: ShaderMask(
                      shaderCallback: (rect) => AppColors.brandGradient.createShader(rect),
                      child: Text(
                        'Find your contacts',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.07),
                          blurRadius: 14,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: TextField(
                      controller: searchController,
                      focusNode: searchFocusNode,
                      onChanged: onSearch,
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: AppColors.surface,
                        hintText: 'Search by name, phone, city, location...',
                        prefixIcon: const Icon(Icons.search_rounded, color: AppColors.primary),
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
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Distinctive WhatsApp send action for the header: a glowing green gradient
/// pill with a paper-plane icon and a live recipient-count badge.
/// A–Z dropdown that filters the list by the first letter of the contact name.
class _LetterFilter extends ConsumerWidget {
  const _LetterFilter();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final letter = ref.watch(letterFilterProvider);
    final letters = List.generate(26, (i) => String.fromCharCode(65 + i));
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
      child: Row(
        children: [
          const Icon(Icons.sort_by_alpha_rounded, size: 18, color: AppColors.textSecondary),
          const SizedBox(width: 8),
          const Text('Filter by letter', style: TextStyle(color: AppColors.textSecondary)),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String?>(
                value: letter,
                isDense: true,
                borderRadius: BorderRadius.circular(12),
                items: [
                  const DropdownMenuItem<String?>(value: null, child: Text('All')),
                  for (final l in letters)
                    DropdownMenuItem<String?>(value: l, child: Text(l)),
                ],
                onChanged: (v) => ref.read(letterFilterProvider.notifier).state = v,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SendWhatsAppButton extends StatelessWidget {
  const _SendWhatsAppButton({super.key, required this.count, required this.onPressed});

  final int count;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(26),
        onTap: onPressed,
        child: Ink(
          padding: const EdgeInsets.fromLTRB(15, 9, 9, 9),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF2BE376), AppColors.whatsapp, Color(0xFF128C7E)],
            ),
            borderRadius: BorderRadius.circular(26),
            boxShadow: [
              BoxShadow(
                color: AppColors.whatsapp.withValues(alpha: 0.45),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.send_rounded, color: Colors.white, size: 18),
              const SizedBox(width: 7),
              const Text(
                'Send',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14),
              ),
              const SizedBox(width: 8),
              // Live recipient-count badge.
              Container(
                constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
                padding: const EdgeInsets.symmetric(horizontal: 7),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$count',
                  style: const TextStyle(
                    color: Color(0xFF128C7E),
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Animated, tappable search prompt shown on the home screen before searching.
/// The centre search icon "breathes" with an expanding radar ping; tapping
/// anywhere focuses the search field and opens the keyboard.
class _SearchPrompt extends StatefulWidget {
  const _SearchPrompt({
    required this.title,
    required this.message,
    required this.onTap,
  });

  final String title;
  final String message;
  final VoidCallback onTap;

  @override
  State<_SearchPrompt> createState() => _SearchPromptState();
}

class _SearchPromptState extends State<_SearchPrompt> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2200))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      behavior: HitTestBehavior.opaque,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 168,
                height: 168,
                child: AnimatedBuilder(
                  animation: _c,
                  builder: (context, child) {
                    final t = _c.value; // 0..1
                    final pingScale = 0.7 + t * 0.7; // expands outward
                    final pingOpacity = (1 - t) * 0.45; // fades as it grows
                    final breathe = 1 + 0.06 * math.sin(t * 2 * math.pi);
                    return Stack(
                      alignment: Alignment.center,
                      children: [
                        const BangleRings(opacity: 0.18, strokeWidth: 7, maxRadiusFactor: 0.9),
                        // Radar ping ring.
                        Opacity(
                          opacity: pingOpacity,
                          child: Transform.scale(
                            scale: pingScale,
                            child: Container(
                              width: 96,
                              height: 96,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: AppColors.primary, width: 2),
                              ),
                            ),
                          ),
                        ),
                        // Breathing search icon.
                        Transform.scale(scale: breathe, child: child),
                      ],
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.all(22),
                    decoration: const BoxDecoration(color: AppColors.surfaceTint, shape: BoxShape.circle),
                    child: const Icon(Icons.search_rounded, size: 44, color: AppColors.primary),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(widget.title, style: Theme.of(context).textTheme.titleMedium, textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Text(widget.message, style: Theme.of(context).textTheme.bodyMedium, textAlign: TextAlign.center),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                decoration: BoxDecoration(
                  gradient: AppColors.brandGradient,
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.3),
                      blurRadius: 14,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.touch_app_rounded, color: Colors.white, size: 17),
                    SizedBox(width: 7),
                    Text(
                      'Tap to search',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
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
