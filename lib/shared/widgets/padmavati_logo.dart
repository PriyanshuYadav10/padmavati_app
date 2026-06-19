import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Brand mark for Padmavati Bangles.
///
/// Renders a vector lotus + the multi-colour "Padmavati" wordmark and the
/// "bangles" subtitle — echoing the supplied logo without needing a binary
/// asset. If you add `assets/images/logo.png`, you can swap [LotusMark] for an
/// `Image.asset` instead.
class PadmavatiLogo extends StatelessWidget {
  const PadmavatiLogo({
    super.key,
    this.size = 96,
    this.showWordmark = true,
    this.wordmarkSize = 26,
  });

  final double size;
  final bool showWordmark;
  final double wordmarkSize;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        LotusMark(size: size),
        if (showWordmark) ...[
          SizedBox(height: size * 0.12),
          _Wordmark(fontSize: wordmarkSize),
        ],
      ],
    );
  }
}

/// The colourful "Padmavati" + "bangles" text, each letter tinted like the logo.
class _Wordmark extends StatelessWidget {
  const _Wordmark({required this.fontSize});

  final double fontSize;

  @override
  Widget build(BuildContext context) {
    const word = 'Padmavati';
    final colors = [
      AppColors.primary, // P
      AppColors.accentOrange, // a
      AppColors.accentGreen, // d
      AppColors.accentBlue, // m
      AppColors.accentMagenta, // a
      AppColors.accentPurple, // v
      AppColors.accentTeal, // a
      AppColors.accentBlue, // t
      AppColors.accentOrange, // i
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        RichText(
          text: TextSpan(
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
            ),
            children: [
              for (int i = 0; i < word.length; i++)
                TextSpan(text: word[i], style: TextStyle(color: colors[i % colors.length])),
            ],
          ),
        ),
        Text(
          'bangles',
          style: TextStyle(
            fontSize: fontSize * 0.62,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
            letterSpacing: 1.0,
          ),
        ),
      ],
    );
  }
}

/// A stylised lotus flower painted with the brand pinks.
class LotusMark extends StatelessWidget {
  const LotusMark({super.key, this.size = 96});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _LotusPainter()),
    );
  }
}

class _LotusPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final center = Offset(w / 2, h * 0.62);

    final outline = Paint()
      ..color = const Color(0xFF1A1A1A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.012
      ..strokeJoin = StrokeJoin.round;

    // Petal fills: light to deep pink for depth.
    final deep = Paint()..color = AppColors.primary;
    final mid = Paint()..color = AppColors.primaryLight;
    final light = Paint()..color = const Color(0xFFFFC1DF);

    // Draw a single petal shaped path, rotated around the center.
    Path petal(double scale) {
      final petalH = h * 0.5 * scale;
      final petalW = w * 0.16 * scale;
      final p = Path();
      p.moveTo(0, 0);
      p.cubicTo(petalW, -petalH * 0.35, petalW, -petalH * 0.85, 0, -petalH);
      p.cubicTo(-petalW, -petalH * 0.85, -petalW, -petalH * 0.35, 0, 0);
      p.close();
      return p;
    }

    void drawLayer({required int count, required double scale, required Paint fill, required double spread}) {
      for (int i = 0; i < count; i++) {
        final t = count == 1 ? 0.0 : (i / (count - 1)) - 0.5; // -0.5..0.5
        final angle = t * spread;
        canvas.save();
        canvas.translate(center.dx, center.dy);
        canvas.rotate(angle);
        final path = petal(scale);
        canvas.drawPath(path, fill);
        canvas.drawPath(path, outline);
        canvas.restore();
      }
    }

    // Back layer (widest spread), then progressively forward & lighter center.
    drawLayer(count: 5, scale: 1.0, fill: deep, spread: math.pi * 1.05);
    drawLayer(count: 5, scale: 0.82, fill: mid, spread: math.pi * 0.62);
    drawLayer(count: 3, scale: 0.62, fill: light, spread: math.pi * 0.34);

    // Center bud
    canvas.drawCircle(Offset(center.dx, center.dy - h * 0.12), w * 0.05, light);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
