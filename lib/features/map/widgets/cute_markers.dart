import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

/// Draws soft, rounded pastel map pins (a teardrop with a white ring and a
/// centred glyph) instead of Google's default markers, for a cuter map.
class CuteMarkers {
  CuteMarkers._();

  /// Builds a pin [BitmapDescriptor] filled with [color] and a white [icon].
  ///
  /// Rendered at high resolution then downscaled to a fixed logical size so it
  /// looks crisp on any device. The teardrop tip sits at the bottom-centre,
  /// matching the marker's default anchor.
  static Future<BitmapDescriptor> pin({
    required Color color,
    required IconData icon,
  }) async {
    const double w = 96;
    const double h = 122;

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    final center = Offset(w / 2, w / 2 + 2);
    final radius = w / 2 - 8;

    // Soft shadow under the pin.
    canvas.drawCircle(
      center.translate(0, 8),
      radius,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.18)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );

    // Teardrop = circle unioned with a pointed tail.
    final body = Path()
      ..addOval(Rect.fromCircle(center: center, radius: radius));
    final tail = Path()
      ..moveTo(center.dx - radius * 0.52, center.dy + radius * 0.5)
      ..lineTo(center.dx, h - 6)
      ..lineTo(center.dx + radius * 0.52, center.dy + radius * 0.5)
      ..close();
    final teardrop = Path.combine(ui.PathOperation.union, body, tail);

    canvas.drawPath(
      teardrop,
      Paint()
        ..color = color
        ..isAntiAlias = true,
    );

    // White ring hugging the circular face.
    canvas.drawCircle(
      center,
      radius - 4,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..color = Colors.white
        ..isAntiAlias = true,
    );

    // Centred glyph.
    final tp = TextPainter(textDirection: TextDirection.ltr)
      ..text = TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(
          fontSize: radius,
          fontFamily: icon.fontFamily,
          package: icon.fontPackage,
          color: Colors.white,
        ),
      )
      ..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));

    final image = await recorder.endRecording().toImage(w.toInt(), h.toInt());
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    return BitmapDescriptor.bytes(
      bytes!.buffer.asUint8List(),
      width: 42,
      height: 53,
    );
  }
}
