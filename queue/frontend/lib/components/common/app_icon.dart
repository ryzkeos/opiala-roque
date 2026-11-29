import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

const _PATHS = <String, String>{
  'home': 'M3 11 L12 4 L21 11 M5 10 L5 20 L19 20 L19 10',
  'ticket': 'M3 7 L21 7 L21 10 C18 10 18 14 21 14 L21 17 L3 17 L3 14 C6 14 6 10 3 10 Z M14 8 L14 16',
  'check': 'M4 12 L9 17 L20 6',
  'box':
      'M4 8 L12 4 L20 8 L20 16 L12 20 L4 16 Z M4 8 L12 12 L20 8 M12 12 L12 20',
  'users': 'O 9 8 3 M3 20 C3 13 15 13 15 20 M16 5 C20 6 20 11 16 11 M18 15 C20 16 21 17 21 20',
  'user': 'O 12 8 4 M4 21 C4 13 20 13 20 21',
  'more': 'O 5 12 1 O 12 12 1 O 19 12 1',
  'bell': 'M6 17 L6 10 C6 2 18 2 18 10 L18 17 M4 17 L20 17 M10 21 L14 21',
  'search': 'O 11 11 6 M16 16 L21 21',
  'filter': 'M4 5 L20 5 L14 12 L14 19 L10 17 L10 12 Z',
  'chevron_down': 'M6 9 L12 15 L18 9',
  'chevron_right': 'M9 6 L15 12 L9 18',
  'back': 'M15 6 L9 12 L15 18',
  'arrow_up': 'M12 20 L12 4 M6 10 L12 4 L18 10',
  'arrow_down': 'M12 4 L12 20 M6 14 L12 20 L18 14',
  'clock': 'O 12 12 9 M12 7 L12 12 L16 14',
  'calendar': 'M4 6 L20 6 L20 20 L4 20 Z M4 10 L20 10 M8 3 L8 8 M16 3 L16 8',
  'eye': 'M2 12 C7 4 17 4 22 12 C17 20 7 20 2 12 Z O 12 12 3',
  'eye_off': 'M2 12 C7 4 17 4 22 12 C17 20 7 20 2 12 Z M4 4 L20 20',
  'help': 'O 12 12 9 M9 9 C10 6 16 7 14 11 C13 12 12 12 12 14 O 12 17 0.5',
  'sun': 'O 12 12 4 M12 2 L12 4 M12 20 L12 22 M2 12 L4 12 M20 12 L22 12 M5 5 L6.5 6.5 M17.5 17.5 L19 19 M5 19 L6.5 17.5 M17.5 6.5 L19 5',
  'moon': 'M20 15 C12 19 5 12 9 4 C1 7 3 21 13 21 C17 21 19 18 20 15 Z',
  'plus': 'M12 5 L12 19 M5 12 L19 12',
  'close': 'M6 6 L18 18 M18 6 L6 18',
  'refresh': 'M20 12 C20 18 13 22 8 19 C3 16 3 8 8 5 C12 3 17 4 19 8 M19 3 L19 8 L14 8',
  'receipt':
      'M6 3 L18 3 L18 21 L15 19 L12 21 L9 19 L6 21 Z M9 8 L15 8 M9 12 L15 12',
  'cash': 'M3 7 L21 7 L21 17 L3 17 Z O 12 12 2.5',
  'map': 'M12 21 C2 11 6 3 12 3 C18 3 22 11 12 21 Z O 12 9 2.5',
  'chart': 'M4 4 L4 20 L20 20 M8 16 L8 12 M12 16 L12 8 M16 16 L16 10',
  'shield': 'M12 3 L20 6 L20 12 C20 17 16 20 12 21 C8 20 4 17 4 12 L4 6 Z',
  'settings': 'M4 7 L20 7 M4 17 L20 17 O 9 7 2.5 O 15 17 2.5',
  'logout': 'M10 4 L4 4 L4 20 L10 20 M10 12 L21 12 M17 8 L21 12 L17 16',
  'edit': 'M4 20 L5 15 L16 4 L20 8 L9 19 Z',
  'alert': 'M12 3 L22 20 L2 20 Z M12 10 L12 14 O 12 17 0.5',
  'inbox': 'M4 13 L7 5 L17 5 L20 13 L20 19 L4 19 Z M4 13 L9 13 L10 16 L14 16 L15 13 L20 13',
  'camera': 'M3 8 L8 8 L10 5 L14 5 L16 8 L21 8 L21 19 L3 19 Z O 12 13 3.5',
  'offline':
      'M7 18 C1 18 2 9 8 10 C9 4 18 5 17 11 C23 11 22 18 18 18 Z M4 4 L20 20',
};

class AppIcon extends StatelessWidget {
  const AppIcon(this.name, {super.key, this.size = Sizes.ICON, this.color});
  final String name;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size.square(size),
      painter: _IconPainter(
        _PATHS[name] ?? _PATHS['help']!,
        color ?? IconTheme.of(context).color ?? AppColors.of(context).text,
      ),
    ),
  );
}

class _IconPainter extends CustomPainter {
  _IconPainter(this.data, this.color);
  final String data;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final tokens = RegExp(r'[MLCZO]|-?\d+(?:\.\d+)?')
        .allMatches(data)
        .map((m) => m.group(0)!)
        .toList();
    final path = Path();
    var index = 0;
    double read() => double.parse(tokens[index++]);
    while (index < tokens.length) {
      switch (tokens[index++]) {
        case 'M':
          path.moveTo(read(), read());
        case 'L':
          path.lineTo(read(), read());
        case 'C':
          path.cubicTo(read(), read(), read(), read(), read(), read());
        case 'Z':
          path.close();
        case 'O':
          final center = Offset(read(), read());
          path.addOval(Rect.fromCircle(center: center, radius: read()));
      }
    }
    canvas.scale(size.width / 24);
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_IconPainter old) =>
      old.data != data || old.color != color;
}
