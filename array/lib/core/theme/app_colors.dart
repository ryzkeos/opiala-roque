import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  static const Color primary = Color(0xFF0F5E4D);
  static const Color primary_dark = Color(0xFF0A4438);
  static const Color primary_soft = Color(0xFFD6EBE3);
  static const Color accent = Color(0xFFE0A82E);
  static const Color accent_soft = Color(0xFFFBEFCF);

  static const Color paper = Color(0xFFF7F4EC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surface_alt = Color(0xFFF0EBDD);
  static const Color outline = Color(0xFFDCD5C2);

  static const Color ink = Color(0xFF1B2B26);
  static const Color ink_soft = Color(0xFF5C6B65);
  static const Color ink_faint = Color(0xFF8E9A94);

  static const Color success = Color(0xFF2E8B57);
  static const Color warning = Color(0xFFC98A12);
  static const Color danger = Color(0xFFC0434B);
  static const Color info = Color(0xFF3F6FB5);

  static const Color dark_paper = Color(0xFF0E1714);
  static const Color dark_surface = Color(0xFF16221E);
  static const Color dark_surface_alt = Color(0xFF1E2D28);
  static const Color dark_outline = Color(0xFF2E403A);
  static const Color dark_ink = Color(0xFFEAF1EE);
  static const Color dark_ink_soft = Color(0xFFA6B5AE);
  static const Color dark_primary = Color(0xFF4FC3A1);

  static const Map<String, Color> denomination = {
    'PHP 1000': Color(0xFF3F6FB5),
    'PHP 500': Color(0xFFD9A520),
    'PHP 200': Color(0xFF3E9B5F),
    'PHP 100': Color(0xFF7A5BB5),
    'PHP 50': Color(0xFFC9505A),
    'PHP 20': Color(0xFFE07B39),
    '20 peso coin': Color(0xFF8A9A5B),
    '10 peso coin': Color(0xFF9AA5B1),
    '5 peso coin': Color(0xFFB08D57),
    '1 peso coin': Color(0xFF7C8B96),
    'Commemorative': Color(0xFFB5527A),
    'Error / misprint': Color(0xFF5C6B65),
  };

  static Color for_denomination(String label) {
    return denomination[label] ?? primary;
  }
}
