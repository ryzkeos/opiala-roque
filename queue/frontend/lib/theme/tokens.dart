import 'package:flutter/material.dart';

class Spacing {
  static const double XS = 4;
  static const double SM = 8;
  static const double MD = 12;
  static const double LG = 16;
  static const double XL = 24;
  static const double XXL = 32;
}

class Radii {
  static const double SMALL = 6;
  static const double MEDIUM = 10;
  static const double LARGE = 16;
}

class Sizes {
  static const double CONTROL_HEIGHT = 48;
  static const double TOUCH_TARGET = 48;
  static const double ICON = 20;
  static const double ICON_LARGE = 32;
  static const double BORDER = 1;
  static const double CONTENT_WIDTH = 960;
  static const double FORM_WIDTH = 480;
  static const double WIDE_BREAKPOINT = 840;
  static const double PHONE_BREAKPOINT = 640;
  static const double POPOVER_WIDTH = 360;
  static const double TILE_BASIS = 140;
  static const double PHOTO_BASIS = 150;
  static const double SEGMENT_BASIS = 104;
  static const double WHEEL_HEIGHT = 240;
}

class TypeScale {
  static const double TITLE = 22;
  static const double SECTION = 16;
  static const double BODY = 14;
  static const double CAPTION = 12;
}

class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.background,
    required this.surface,
    required this.border,
    required this.text,
    required this.muted,
    required this.accent,
    required this.on_accent,
    required this.success,
    required this.warning,
    required this.error,
    required this.info,
  });
  final Color background;
  final Color surface;
  final Color border;
  final Color text;
  final Color muted;
  final Color accent;
  final Color on_accent;
  final Color success;
  final Color warning;
  final Color error;
  final Color info;

  static const DARK = AppColors(
    background: Color(0xFF000000),
    surface: Color(0xFF0E0E10),
    border: Color(0xFF66666E),
    text: Color(0xFFF2F2F3),
    muted: Color(0xFFA6A6AD),
    accent: Color(0xFFD9B871),
    on_accent: Color(0xFF17120A),
    success: Color(0xFF6FCF8E),
    warning: Color(0xFFE7B84B),
    error: Color(0xFFFF8A80),
    info: Color(0xFF85B8FF),
  );

  static const LIGHT = AppColors(
    background: Color(0xFFF7F7F8),
    surface: Color(0xFFFFFFFF),
    border: Color(0xFF85858C),
    text: Color(0xFF141416),
    muted: Color(0xFF55555C),
    accent: Color(0xFF7A5A14),
    on_accent: Color(0xFFFFFFFF),
    success: Color(0xFF17693A),
    warning: Color(0xFF875300),
    error: Color(0xFFB3261E),
    info: Color(0xFF1456A8),
  );

  static AppColors of(BuildContext context) =>
      Theme.of(context).extension<AppColors>() ?? DARK;

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) =>
      other is AppColors && t > 0.5 ? other : this;
}
