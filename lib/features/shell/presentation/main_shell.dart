import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../settings/presentation/screens/settings_screen.dart';
import '../../contacts/presentation/screens/add_edit_contact_screen.dart';
import '../../contacts/presentation/screens/home_screen.dart';
import '../../whatsapp/presentation/providers/wa_providers.dart';
import '../../whatsapp/presentation/screens/conversations_screen.dart';
import '../../whatsapp/presentation/screens/gallery_screen.dart';

/// App shell hosting the primary tabs (Home, Chats, Gallery, Settings) behind a
/// custom bottom navigation bar with a raised central "Add Contact" button.
class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  int _index = 0;

  static const _tabs = [
    HomeScreen(),
    ConversationsScreen(),
    GalleryScreen(),
    SettingsScreen(),
  ];

  void _openAddContact() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const AddEditContactScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final unread = ref.watch(unreadCountProvider);
    return Scaffold(
      body: IndexedStack(index: _index, children: _tabs),
      bottomNavigationBar: _BangleNavBar(
        index: _index,
        unread: unread,
        onSelect: (i) => setState(() => _index = i),
        onAdd: _openAddContact,
      ),
    );
  }
}

/// Floating nav bar: a rounded pill with Home / Chats on the left, Gallery /
/// Settings on the right, and a raised gradient "Add Contact" button centred.
class _BangleNavBar extends StatelessWidget {
  const _BangleNavBar({
    required this.index,
    required this.unread,
    required this.onSelect,
    required this.onAdd,
  });

  final int index;
  final int unread;
  final ValueChanged<int> onSelect;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
        child: SizedBox(
          height: 74,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  height: 62,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(color: AppColors.border),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.12),
                        blurRadius: 22,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _NavItem(
                          icon: Icons.home_rounded,
                          label: 'Home',
                          selected: index == 0,
                          onTap: () => onSelect(0),
                        ),
                      ),
                      Expanded(
                        child: _NavItem(
                          icon: Icons.chat_rounded,
                          label: 'Chats',
                          selected: index == 1,
                          badge: unread,
                          onTap: () => onSelect(1),
                        ),
                      ),
                      const SizedBox(width: 68),
                      Expanded(
                        child: _NavItem(
                          icon: Icons.photo_library_rounded,
                          label: 'Gallery',
                          selected: index == 2,
                          onTap: () => onSelect(2),
                        ),
                      ),
                      Expanded(
                        child: _NavItem(
                          icon: Icons.settings_rounded,
                          label: 'Settings',
                          selected: index == 3,
                          onTap: () => onSelect(3),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Center(child: _AddButton(onTap: onAdd)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badge = 0,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primary : AppColors.textHint;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Icon(icon, color: color, size: 23),
              if (badge > 0)
                Positioned(
                  right: -8,
                  top: -5,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    constraints: const BoxConstraints(minWidth: 16),
                    decoration: const BoxDecoration(
                      color: AppColors.whatsapp,
                      borderRadius: BorderRadius.all(Radius.circular(8)),
                    ),
                    child: Text(
                      badge > 99 ? '99+' : '$badge',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 10.5,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            height: 4,
            width: selected ? 18 : 0,
            decoration: const BoxDecoration(
              gradient: AppColors.brandGradient,
              borderRadius: BorderRadius.all(Radius.circular(4)),
            ),
          ),
        ],
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 62,
        height: 62,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.surface,
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.35),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        padding: const EdgeInsets.all(4),
        child: Container(
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: AppColors.brandGradient,
          ),
          child: const Icon(Icons.add_rounded, color: Colors.white, size: 30),
        ),
      ),
    );
  }
}
