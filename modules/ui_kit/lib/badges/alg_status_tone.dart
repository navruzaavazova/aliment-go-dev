import 'package:flutter/widgets.dart';
import 'package:ui_kit/theme/alg_colors.dart';

/// Тон статуса — что статус значит для пользователя (SPEC §2.1).
///
/// Кит знает только тоны: какой статус документа или дела в какой тон
/// уходит и как он подписан, решает фича (словарь статусов — ⏳ Q23).
enum AlgStatusTone {
  /// Ждём ответа второй стороны: пристава, суда, ОСП. Единственное место
  /// жёлтого — плотная заливка, не тинт (SPEC §7, правило 1).
  awaitingOtherSide,

  /// Нужно действие пользователя.
  needsUser,

  /// Ещё в работе у нас.
  inProgress,

  /// Готово.
  done,

  /// Тупик, из которого есть выход.
  deadEnd;

  /// Заливка, граница и цвет текста тона в текущей теме.
  AlgStatusPalette paletteOf(AlgColors colors) => switch (this) {
    AlgStatusTone.awaitingOtherSide => (
      fill: colors.tertiary,
      border: null,
      foreground: colors.onTertiary,
    ),
    AlgStatusTone.needsUser => (
      fill: colors.tintOf(colors.primary),
      border: colors.borderOf(colors.primary),
      foreground: colors.accentText,
    ),
    // Текст на `containerHigh` — всегда `onSurfaceVariant` (SPEC §7, правило 13).
    AlgStatusTone.inProgress => (
      fill: colors.containerHigh,
      border: null,
      foreground: colors.onSurfaceVariant,
    ),
    AlgStatusTone.done => (
      fill: colors.tintOf(colors.success),
      border: colors.borderOf(colors.success),
      foreground: colors.success,
    ),
    AlgStatusTone.deadEnd => (
      fill: colors.tintOf(colors.error),
      border: colors.borderOf(colors.error),
      foreground: colors.error,
    ),
  };
}

/// Цвета тона: заливка, граница (у плотных тонов её нет) и текст.
typedef AlgStatusPalette = ({Color fill, Color? border, Color foreground});
