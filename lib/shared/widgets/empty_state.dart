import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'bangle_rings.dart';

/// Friendly empty / error placeholder.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 150,
              height: 150,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const BangleRings(opacity: 0.22, strokeWidth: 7, maxRadiusFactor: 0.9),
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: const BoxDecoration(color: AppColors.surfaceTint, shape: BoxShape.circle),
                    child: Icon(icon, size: 44, color: AppColors.primary),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Text(title, style: Theme.of(context).textTheme.titleMedium, textAlign: TextAlign.center),
            if (message != null) ...[
              const SizedBox(height: 8),
              Text(
                message!,
                style: Theme.of(context).textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ],
            if (action != null) ...[const SizedBox(height: 20), action!],
          ],
        ),
      ),
    );
  }
}
