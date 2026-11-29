import 'package:flutter/material.dart';

import 'tokens.dart';

ThemeData build_theme(Brightness brightness) {
  final colors = brightness == Brightness.dark
      ? AppColors.DARK
      : AppColors.LIGHT;
  final scheme =
      ColorScheme.fromSeed(
        seedColor: colors.accent,
        brightness: brightness,
      ).copyWith(
        primary: colors.accent,
        onPrimary: colors.on_accent,
        surface: colors.surface,
        onSurface: colors.text,
        onSurfaceVariant: colors.muted,
        outline: colors.border,
        error: colors.error,
      );
  OutlineInputBorder border(Color color, [double width = Sizes.BORDER]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.MEDIUM),
        borderSide: BorderSide(color: color, width: width),
      );
  TextStyle style(double size, [FontWeight weight = FontWeight.w400]) =>
      TextStyle(
        fontSize: size,
        fontWeight: weight,
        color: colors.text,
        height: 1.4,
      );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: colors.background,
    extensions: [colors],
    textTheme: TextTheme(
      titleLarge: style(TypeScale.TITLE, FontWeight.w700),
      titleMedium: style(TypeScale.SECTION, FontWeight.w600),
      bodyLarge: style(TypeScale.BODY),
      bodyMedium: style(TypeScale.BODY),
      bodySmall: style(TypeScale.CAPTION).copyWith(color: colors.muted),
      labelLarge: style(TypeScale.BODY, FontWeight.w600),
    ),
    dividerColor: colors.border,
    focusColor: colors.accent.withAlpha(60),
    inputDecorationTheme: InputDecorationTheme(
      filled: false,
      labelStyle: TextStyle(color: colors.muted),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: Spacing.MD,
        vertical: Spacing.LG,
      ),
      enabledBorder: border(colors.border),
      disabledBorder: border(colors.border),
      focusedBorder: border(colors.accent, 2),
      errorBorder: border(colors.error),
      focusedErrorBorder: border(colors.error, 2),
    ),
  );
}
