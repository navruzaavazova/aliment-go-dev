import 'package:flutter/widgets.dart';
import 'package:ui_kit/theme/alg_shapes.dart';

/// Каркас экрана: шапка, скролл, липкая панель, поля в строку (SPEC §3,
/// `tokens.json` → `layout`).
///
/// Не `ThemeExtension`: геометрия от темы не зависит. Горизонтальный отступ,
/// промежуток и тач-зона — в [AlgShapes], здесь на них ссылки, а не копии.
///
/// Безопасные зоны макета (сверху 58, снизу 34) и нижний отступ липкой
/// панели 42 — рамка iPhone в макете, а не токены: в коде их даёт
/// `MediaQuery.viewPadding`, а панель добавляет только свой [stickyBarPadding].
abstract final class AlgLayout {
  /// Шапка экрана с `ScreenHeader`: 4 · 20 · 12.
  static const EdgeInsets headerPadding = EdgeInsets.fromLTRB(
    AlgShapes.screenPadding,
    4,
    AlgShapes.screenPadding,
    12,
  );

  /// Шапка корневого экрана (заголовок `display` + `IconCircleButton`): 8 · 20 · 12.
  static const EdgeInsets rootHeaderPadding = EdgeInsets.fromLTRB(
    AlgShapes.screenPadding,
    8,
    AlgShapes.screenPadding,
    12,
  );

  /// Отступ `StepProgress` от подзаголовка шапки.
  static const double progressGapTop = 10;

  /// Скролл экрана: одна колонка, отступ по бокам, между блоками [screenGap].
  static const EdgeInsets scrollPadding = EdgeInsets.symmetric(
    horizontal: AlgShapes.screenPadding,
  );

  /// Промежуток между блоками скролла.
  static const double screenGap = AlgShapes.gridGap;

  /// Отступ сверху у названия первым блоком скролла — на экранах без
  /// `ScreenHeader` с названием (вход, документ).
  static const double titleGapTop = 8;

  /// Собственный отступ липкой панели: 12 · 20 · 12. Снизу к нему
  /// прибавляется `MediaQuery.viewPadding.bottom`.
  static const EdgeInsets stickyBarPadding = EdgeInsets.fromLTRB(
    AlgShapes.screenPadding,
    12,
    AlgShapes.screenPadding,
    12,
  );

  /// Промежуток между двумя полями в строку (`1fr 1fr` и `1.4fr 1fr`).
  static const double twoUpGap = 10;

  /// Доли пары «номер + дата» — `1.4fr 1fr` в целых `flex`.
  static const int numberFieldFlex = 7;

  /// Доля даты в паре «номер + дата».
  static const int dateFieldFlex = 5;
}
