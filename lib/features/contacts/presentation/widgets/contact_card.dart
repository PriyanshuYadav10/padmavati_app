import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/models/contact.dart';

/// A single contact card with select / edit / delete actions.
class ContactCard extends StatelessWidget {
  const ContactCard({
    super.key,
    required this.contact,
    required this.selected,
    required this.onTap,
    required this.onLongPress,
    required this.onToggleSelect,
    required this.onEdit,
    required this.onDelete,
  });

  final Contact contact;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback onToggleSelect;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.accentFor(contact.name);
    final initial = contact.name.isNotEmpty ? contact.name[0].toUpperCase() : '?';

    return Card(
      color: selected ? AppColors.surfaceTint : AppColors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: selected ? AppColors.primary : AppColors.border,
          width: selected ? 1.8 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Signature accent stripe (deterministic colour per contact).
              Container(
                width: 5,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: selected
                        ? [AppColors.primary, AppColors.secondary]
                        : [accent, accent.withValues(alpha: 0.5)],
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Avatar(initial: initial, accent: accent),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          contact.name,
                          style: Theme.of(context).textTheme.titleMedium,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            const Icon(Icons.phone_rounded, size: 14, color: AppColors.textHint),
                            const SizedBox(width: 4),
                            Text(contact.phone, style: Theme.of(context).textTheme.bodyMedium),
                          ],
                        ),
                      ],
                    ),
                  ),
                  // Menu (edit/delete) with a circular selection toggle beneath.
                  SizedBox(
                    width: 40,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        PopupMenuButton<String>(
                          padding: EdgeInsets.zero,
                          iconSize: 20,
                          splashRadius: 22,
                          constraints: const BoxConstraints(minWidth: 36, minHeight: 32),
                          icon: const Icon(Icons.more_vert_rounded, color: AppColors.textHint),
                          onSelected: (v) => v == 'edit' ? onEdit() : onDelete(),
                          itemBuilder: (_) => const [
                            PopupMenuItem(value: 'edit', child: Text('Edit')),
                            PopupMenuItem(value: 'delete', child: Text('Delete')),
                          ],
                        ),
                        const SizedBox(height: 6),
                        _SelectCheck(selected: selected, onTap: onToggleSelect),
                      ],
                    ),
                  ),
                ],
              ),
              if (contact.location.isNotEmpty || contact.city.isNotEmpty) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(Icons.place_rounded, size: 15, color: AppColors.primary),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        [contact.location, contact.city].where((e) => e.isNotEmpty).join(', '),
                        style: Theme.of(context).textTheme.bodyMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
              if (contact.businessType.isNotEmpty || contact.notes.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (contact.businessType.isNotEmpty)
                      _Tag(label: contact.businessType, color: accent),
                    if (contact.notes.isNotEmpty)
                      // Bound the width so the notes ellipsize. (A Flexible can't
                      // be used here — Wrap children don't accept flex parent data.)
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.sizeOf(context).width * 0.6,
                        ),
                        child: Text(
                          contact.notes,
                          style: Theme.of(context).textTheme.bodySmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                ),
              ],
              if (contact.createdAt != null) ...[
                const SizedBox(height: 10),
                Text(
                  'Added ${DateFormat('dd MMM yyyy').format(contact.createdAt!)}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textHint),
                ),
              ],
                    ],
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

class _Avatar extends StatelessWidget {
  const _Avatar({required this.initial, required this.accent});

  final String initial;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    // "Bangle ring" avatar: a gradient ring around the contact's initial.
    return Container(
      width: 48,
      height: 48,
      padding: const EdgeInsets.all(2.5),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [accent, accent.withValues(alpha: 0.5)],
        ),
      ),
      child: Container(
        decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.surface),
        alignment: Alignment.center,
        child: Text(
          initial,
          style: TextStyle(color: accent, fontWeight: FontWeight.w700, fontSize: 19),
        ),
      ),
    );
  }
}

/// Circular, brand-styled selection toggle (replaces the square checkbox so it
/// fits the rounded, gradient card aesthetic).
class _SelectCheck extends StatelessWidget {
  const _SelectCheck({required this.selected, required this.onTap});

  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: selected ? AppColors.brandGradient : null,
          color: selected ? null : AppColors.surface,
          border: selected ? null : Border.all(color: AppColors.textHint, width: 1.6),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.35),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: selected ? const Icon(Icons.check_rounded, size: 16, color: Colors.white) : null,
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 12),
      ),
    );
  }
}
