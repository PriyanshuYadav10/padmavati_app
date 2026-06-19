import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// 3x4 numeric keypad used by the passcode screen.
class PasscodeKeypad extends StatelessWidget {
  const PasscodeKeypad({super.key, required this.onDigit, required this.onBackspace});

  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;

  @override
  Widget build(BuildContext context) {
    final keys = ['1', '2', '3', '4', '5', '6', '7', '8', '9', '', '0', '<'];
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 320),
      child: GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
        childAspectRatio: 1.5,
        children: keys.map((k) {
          if (k.isEmpty) return const SizedBox.shrink();
          if (k == '<') {
            return _KeyButton(
              onTap: onBackspace,
              child: const Icon(Icons.backspace_outlined, color: AppColors.textSecondary),
            );
          }
          return _KeyButton(
            onTap: () => onDigit(k),
            child: Text(
              k,
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _KeyButton extends StatelessWidget {
  const _KeyButton({required this.child, required this.onTap});

  final Widget child;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceTint,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Center(child: child),
      ),
    );
  }
}
