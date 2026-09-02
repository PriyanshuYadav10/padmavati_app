import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;

/// Burns text (the user's caption) into an image so it becomes a permanent part
/// of the uploaded/saved photo — drawn in the bottom-right, like a label.
class ImageStamp {
  ImageStamp._();

  /// Draws [text] in the bottom-right of the image at [src] and returns a new
  /// PNG [File]. If the text is empty or anything fails, returns [src] unchanged.
  static Future<File> stampBottomRight(File src, String text) async {
    final label = text.trim();
    if (label.isEmpty) return src;
    try {
      final bytes = await src.readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      final image = frame.image;
      final w = image.width.toDouble();
      final h = image.height.toDouble();

      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder, Rect.fromLTWH(0, 0, w, h));
      canvas.drawImage(image, Offset.zero, Paint());

      final fontSize = (w * 0.065).clamp(34.0, 130.0);
      final pad = fontSize * 0.5;
      final margin = w * 0.03;

      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            color: Colors.white,
            fontSize: fontSize,
            fontWeight: FontWeight.w700,
            shadows: const [Shadow(color: Colors.black54, blurRadius: 4, offset: Offset(0, 1))],
          ),
        ),
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.right,
      )..layout(maxWidth: w * 0.85);

      final boxW = tp.width + pad * 2;
      final boxH = tp.height + pad * 1.2;
      final left = w - margin - boxW;
      final top = h - margin - boxH;

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left, top, boxW, boxH),
          Radius.circular(fontSize * 0.35),
        ),
        Paint()..color = Colors.black.withValues(alpha: 0.45),
      );
      tp.paint(canvas, Offset(left + pad, top + pad * 0.6));

      final picture = recorder.endRecording();
      final out = await picture.toImage(image.width, image.height);
      final png = await out.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      out.dispose();
      if (png == null) return src;

      // dart:ui only exports PNG, which is huge and can exceed the server's
      // upload limit (silently emptying $_POST → "Provide conversationId or to").
      // Re-encode to a compact JPEG before returning — done on a background
      // isolate (via compute) so a large photo doesn't freeze the UI.
      final pngBytes = png.buffer.asUint8List();
      final jpg = await compute(_pngToJpg, pngBytes);
      final outFile =
          File('${src.parent.path}/stamped_${DateTime.now().millisecondsSinceEpoch}.jpg');
      await outFile.writeAsBytes(jpg ?? pngBytes);
      return outFile;
    } catch (_) {
      return src; // never block sending if stamping fails
    }
  }

  /// Decode PNG → encode compact JPEG. Top-level-safe for [compute] so the
  /// CPU-heavy work runs off the main isolate.
  static Uint8List? _pngToJpg(Uint8List pngBytes) {
    final decoded = img.decodePng(pngBytes);
    if (decoded == null) return null;
    return img.encodeJpg(decoded, quality: 85);
  }
}
