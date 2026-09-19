import 'package:flutter/material.dart';

/// Палитра дебаг-экрана — своя, не из дизайн-системы: экран служебный,
/// его вид не должен ездить вслед за токенами продукта.
abstract final class DebugColors {
  static const Color background = Color(0xFF14161A);
  static const Color surface = Color(0xFF1E2126);
  static const Color border = Color(0xFF2C3037);
  static const Color text = Color(0xFFE8EAED);
  static const Color textMuted = Color(0xFF9AA0A6);
  static const Color accent = Color(0xFF7CC4FA);
  static const Color danger = Color(0xFFF28B82);
}

ThemeData buildDebugTheme() {
  final base = ThemeData.dark(useMaterial3: true);

  return base.copyWith(
    scaffoldBackgroundColor: DebugColors.background,
    colorScheme: base.colorScheme.copyWith(
      surface: DebugColors.background,
      primary: DebugColors.accent,
      error: DebugColors.danger,
    ),
    textTheme: base.textTheme.apply(
      bodyColor: DebugColors.text,
      displayColor: DebugColors.text,
    ),
  );
}
