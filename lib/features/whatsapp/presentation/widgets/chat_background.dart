import 'package:flutter/material.dart';

/// A WhatsApp-style chat wallpaper: the classic beige paper tone with a very
/// faint, tiled doodle pattern painted over it. Purely decorative.
class ChatDoodleBackground extends StatelessWidget {
  const ChatDoodleBackground({super.key});

  static const Color paper = Color(0xFFECE5DD);

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DoodlePainter(),
      size: Size.infinite,
      child: const SizedBox.expand(),
    );
  }
}

class _DoodlePainter extends CustomPainter {
  // A small rotating set of faint doodle glyphs.
  static const _icons = <IconData>[
    Icons.favorite,
    Icons.star,
    Icons.chat_bubble,
    Icons.camera_alt,
    Icons.music_note,
    Icons.wb_sunny,
    Icons.local_florist,
    Icons.emoji_emotions,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    // Base paper colour.
    canvas.drawRect(Offset.zero & size, Paint()..color = ChatDoodleBackground.paper);

    const step = 68.0;
    final glyphColor = const Color(0xFF6B6259).withValues(alpha: 0.06);
    var row = 0;
    for (double y = 12; y < size.height + step; y += step) {
      var col = 0;
      // Offset alternate rows for a scattered look.
      final xStart = (row.isEven) ? 12.0 : 12.0 + step / 2;
      for (double x = xStart; x < size.width + step; x += step) {
        final icon = _icons[(row * 3 + col) % _icons.length];
        final tp = TextPainter(
          textDirection: TextDirection.ltr,
          text: TextSpan(
            text: String.fromCharCode(icon.codePoint),
            style: TextStyle(
              fontSize: 24,
              fontFamily: icon.fontFamily,
              package: icon.fontPackage,
              color: glyphColor,
            ),
          ),
        )..layout();
        tp.paint(canvas, Offset(x, y));
        col++;
      }
      row++;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
