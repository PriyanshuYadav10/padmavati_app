import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Signature brand motif: concentric multi-colour "bangle" rings.
///
/// Echoes a stack of bangles viewed top-down, using the rainbow accent palette
/// from the logo wordmark. Used as a decorative backdrop on the splash screen,
/// headers and empty states to give the app a distinctive, on-brand texture.
class BangleRings extends StatelessWidget {
  const BangleRings({
    super.key,
    this.colors = AppColors.accents,
    this.opacity = 0.16,
    this.strokeWidth = 7,
    this.maxRadiusFactor = 0.95,
    this.center = const Alignment(0, 0),
  });

  final List<Color> colors;
  final double opacity;
  final double strokeWidth;

  /// Radius of the outermost ring as a fraction of the box's shortest side.
  final double maxRadiusFactor;

  /// Where the rings are centred within the box.
  final Alignment center;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.infinite,
      painter: _BangleRingsPainter(
        colors: colors,
        opacity: opacity,
        strokeWidth: strokeWidth,
        maxRadiusFactor: maxRadiusFactor,
        center: center,
      ),
    );
  }
}

class _BangleRingsPainter extends CustomPainter {
  _BangleRingsPainter({
    required this.colors,
    required this.opacity,
    required this.strokeWidth,
    required this.maxRadiusFactor,
    required this.center,
  });

  final List<Color> colors;
  final double opacity;
  final double strokeWidth;
  final double maxRadiusFactor;
  final Alignment center;

  @override
  void paint(Canvas canvas, Size size) {
    final origin = center.alongSize(size);
    final maxR = size.shortestSide * maxRadiusFactor / 2;
    final count = colors.length;
    if (count == 0 || maxR <= 0) return;

    for (int i = 0; i < count; i++) {
      // Rings step inward from the outermost colour.
      final r = maxR * (1 - i / (count + 1.2));
      if (r <= strokeWidth) continue;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..color = colors[i % colors.length].withValues(alpha: opacity);
      canvas.drawCircle(origin, r, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _BangleRingsPainter old) =>
      old.opacity != opacity ||
      old.strokeWidth != strokeWidth ||
      old.maxRadiusFactor != maxRadiusFactor ||
      old.center != center ||
      old.colors != colors;
}
