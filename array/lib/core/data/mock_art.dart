import 'dart:ui';

import 'package:flutter/painting.dart';

class MockArt {
  MockArt._();

  static const List<Color> _colors = [
    Color(0xFF3E6FB0),
    Color(0xFFE0B100),
    Color(0xFF3E9B5B),
    Color(0xFF7A56B0),
    Color(0xFFC8483E),
    Color(0xFFE68A2E),
    Color(0xFFC9A24A),
    Color(0xFFB89A4F),
    Color(0xFFA9ADB3),
    Color(0xFFB9BDC4),
    Color(0xFFC9A24A),
    Color(0xFF2F8F9D),
  ];

  static const List<String> _numbers = [
    '1000',
    '500',
    '200',
    '100',
    '50',
    '20',
    '20',
    '10',
    '5',
    '1',
    'COMM',
    'ERROR',
  ];

  static const Color _white = Color(0xFFFFFFFF);
  static const Color _black = Color(0xFF000000);

  static Future<List<int>> render({
    required int slot_index,
    required String series,
    required int year,
    required String serial,
    required bool front,
  }) async {
    final is_coin = slot_index >= 6 && slot_index <= 10;
    final width = is_coin ? 360 : 640;
    final height = is_coin ? 360 : 320;
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder);
    final base = _colors[slot_index.clamp(0, _colors.length - 1).toInt()];
    if (is_coin) {
      _coin(canvas, width.toDouble(), base, slot_index, series, year, front);
    } else {
      _bill(canvas, width.toDouble(), height.toDouble(), base, slot_index,
          series, year, serial, front);
    }
    final picture = recorder.endRecording();
    final image = await picture.toImage(width, height);
    final data = await image.toByteData(format: ImageByteFormat.png);
    image.dispose();
    return data!.buffer.asUint8List();
  }

  static void _text(
    Canvas canvas,
    String text,
    Offset at, {
    required double size,
    double width = 600,
    Color color = _white,
    FontWeight weight = FontWeight.w800,
    TextAlign align = TextAlign.left,
    double spacing = 0,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: size,
          fontWeight: weight,
          letterSpacing: spacing,
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: align,
      maxLines: 1,
      ellipsis: '...',
    );
    painter.layout(minWidth: width, maxWidth: width);
    painter.paint(canvas, at);
  }

  static void _bill(
    Canvas canvas,
    double w,
    double h,
    Color base,
    int slot,
    String series,
    int year,
    String serial,
    bool front,
  ) {
    final rect = Rect.fromLTWH(0, 0, w, h);
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(28));
    final light = Color.lerp(base, _white, front ? 0.22 : 0.1)!;
    final dark = Color.lerp(base, _black, front ? 0.12 : 0.3)!;
    canvas.drawRRect(
      rrect,
      Paint()
        ..shader = LinearGradient(
          colors: [light, base, dark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(rect),
    );
    canvas.save();
    canvas.clipRRect(rrect);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = _white.withAlpha(front ? 46 : 30);
    if (front) {
      for (var i = 1; i <= 8; i++) {
        canvas.drawCircle(Offset(w * 0.78, h * 0.5), 18.0 * i + 10, line);
      }
    } else {
      for (var x = 0.0; x < w; x += 32) {
        canvas.drawLine(Offset(x, 0), Offset(x, h), line);
      }
      for (var y = 0.0; y < h; y += 32) {
        canvas.drawLine(Offset(0, y), Offset(w, y), line);
      }
    }
    for (var x = -h; x < w; x += 28) {
      canvas.drawLine(
        Offset(x, h),
        Offset(x + h, 0),
        Paint()
          ..strokeWidth = 2
          ..color = _white.withAlpha(16),
      );
    }
    canvas.restore();
    canvas.drawRRect(
      rrect.deflate(12),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = _white.withAlpha(120),
    );
    if (front) {
      _text(canvas, 'PHP', const Offset(38, 34),
          size: 26, spacing: 6, width: 200);
      _text(canvas, _numbers[slot], const Offset(34, 66),
          size: slot == 11 ? 76 : 118, width: 420);
      _text(canvas, series.toUpperCase(), Offset(38, h - 78),
          size: 22, weight: FontWeight.w700, width: w * 0.62);
      _text(canvas, '$year', Offset(38, h - 48), size: 28, width: 200);
    } else {
      _text(canvas, series.toUpperCase(), Offset(0, h * 0.34),
          size: 30, weight: FontWeight.w700, width: w, align: TextAlign.center);
      _text(canvas, '$year', Offset(0, h * 0.5), size: 44, width: w,
          align: TextAlign.center);
      if (serial.isNotEmpty) {
        _text(canvas, serial, Offset(0, h - 56), size: 26, width: w - 40,
            weight: FontWeight.w700, align: TextAlign.right, spacing: 3);
      }
    }
    _watermark(canvas, w, h);
  }

  static void _coin(
    Canvas canvas,
    double size,
    Color base,
    int slot,
    String series,
    int year,
    bool front,
  ) {
    final center = Offset(size / 2, size / 2);
    final radius = size / 2 - 8;
    final rect = Rect.fromCircle(center: center, radius: radius);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Color.lerp(base, _white, 0.35)!,
            base,
            Color.lerp(base, _black, 0.28)!,
          ],
          stops: const [0.0, 0.65, 1.0],
          center: const Alignment(-0.3, -0.35),
        ).createShader(rect),
    );
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..color = _white.withAlpha(150);
    canvas.drawCircle(center, radius - 12, ring..strokeWidth = 4);
    canvas.drawCircle(center, radius - 34, ring..strokeWidth = 2);
    if (front) {
      _text(canvas, _numbers[slot], Offset(0, size * 0.3),
          size: slot == 10 ? 62 : 110, width: size, align: TextAlign.center,
          color: Color.lerp(base, _black, 0.55)!);
      _text(canvas, series.toUpperCase(), Offset(0, size * 0.14),
          size: 18, weight: FontWeight.w700, width: size,
          align: TextAlign.center, color: Color.lerp(base, _black, 0.55)!);
      _text(canvas, '$year', Offset(0, size * 0.74), size: 34, width: size,
          align: TextAlign.center, color: Color.lerp(base, _black, 0.55)!);
    } else {
      _text(canvas, 'PISO', Offset(0, size * 0.38), size: 80, width: size,
          align: TextAlign.center, color: Color.lerp(base, _black, 0.55)!);
    }
    _watermark(canvas, size, size);
  }

  static void _watermark(Canvas canvas, double w, double h) {
    canvas.save();
    canvas.translate(w / 2, h / 2);
    canvas.rotate(-0.35);
    _text(canvas, 'MOCKUP', const Offset(-150, -26),
        size: 52, width: 300, align: TextAlign.center, spacing: 6,
        color: _white.withAlpha(70));
    canvas.restore();
  }
}
