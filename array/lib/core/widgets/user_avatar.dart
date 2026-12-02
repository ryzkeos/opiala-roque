import 'dart:io';

import 'package:flutter/material.dart';

import '../storage/photo_store.dart';

class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.name, this.size = 44, this.photo});

  final String name;
  final double size;
  final String? photo;

  static const List<Color> _palette = [
    Color(0xFF0F5E4D),
    Color(0xFF3F6FB5),
    Color(0xFF7A5BB5),
    Color(0xFFC9505A),
    Color(0xFFE07B39),
    Color(0xFF2E8B57),
  ];

  @override
  Widget build(BuildContext context) {
    final seed = name.codeUnits.fold<int>(0, (sum, unit) => sum + unit);
    final color = _palette[seed % _palette.length];
    final initials = name
        .split(' ')
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0].toUpperCase())
        .join();
    final initials_widget = Text(
      initials,
      style: TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w800,
        fontSize: size * 0.36,
      ),
    );
    final file = photo == null ? null : _file(photo!);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color.lerp(color, Colors.white, 0.25)!, color],
        ),
      ),
      child: file == null
          ? initials_widget
          : Image.file(
              file,
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => initials_widget,
            ),
    );
  }

  static File? _file(String reference) {
    final direct = File(reference);
    if (direct.existsSync()) return direct;
    final stored = PhotoStore.file_for(reference);
    return (stored != null && stored.existsSync()) ? stored : null;
  }
}
