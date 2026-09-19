import 'package:flutter/material.dart';
import 'package:ui_kit/theme/alg_colors.dart';

/// Доступ к цветам кита из виджета: `context.alg.primary`.
///
/// `Theme.of(context).extension<AlgColors>()` в коде виджетов не пишем — только
/// через этот геттер (`!` запрещён линтом, а без него у каждого обращения
/// появился бы свой fallback).
extension AlgThemeContext on BuildContext {
  /// Цвета текущей темы.
  ///
  /// Расширения в теме нет только в двух случаях: `MaterialApp` собран мимо
  /// `AlgTheme` (тест, чужой `Theme`) или виджет кита попал в поддерево
  /// со сброшенной темой. Оба — ошибка сборки дерева, но падать в рантайме
  /// из-за цвета неправильно: отдаём светлый набор.
  AlgColors get alg => Theme.of(this).extension<AlgColors>() ?? AlgColors.light;
}
