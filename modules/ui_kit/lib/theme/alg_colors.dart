import 'dart:ui' show lerpDouble;

import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

/// Цветовые токены кита: одни имена, два набора значений (light и dark).
///
/// Живут в теме как [ThemeExtension], а не статикой: экран берёт цвет через
/// `context.alg`, поэтому смена темы перекрашивает всё дерево без ветвлений
/// в коде виджетов. Константы [light] и [dark] публичны только для мест выше
/// `MaterialApp` (экран несостоявшегося старта) и для тестов.
///
/// Тинты — не отдельные токены, а шкала прозрачности поверх базового цвета:
/// [tintOf] / [tintHiOf] / [borderOf] для цветных ролей и [neutral]-версии
/// для нейтральных. Так в ките нет случайных `.05 / .09 / .26`.
class AlgColors extends ThemeExtension<AlgColors> with Equatable {
  const AlgColors({
    required this.background,
    required this.containerLow,
    required this.containerHigh,
    required this.glass,
    required this.hairline,
    required this.onSurface,
    required this.onSurfaceVariant,
    required this.onSurfaceMuted,
    required this.onSurfaceDisabled,
    required this.outline,
    required this.outlineVariant,
    required this.pillBg,
    required this.primary,
    required this.onPrimary,
    required this.accentText,
    required this.primaryContainer,
    required this.primaryDisabled,
    required this.onPrimaryDisabled,
    required this.primaryFillTrack,
    required this.primaryFillBar,
    required this.primaryFillGlow,
    required this.success,
    required this.onSuccess,
    required this.tertiary,
    required this.onTertiary,
    required this.error,
    required this.sheetHandle,
    required this.scrim,
    required this.fieldDisabled,
    required this.shimmerBase,
    required this.shimmerHi,
    required this.shadow,
    required this.sheetShadow,
    required this.neutral,
    required this.tint,
    required this.tintHi,
    required this.tintBorder,
    required this.neutralTint,
    required this.neutralTintHi,
    required this.neutralBorder,
  });

  /// Синий бренда `#3F6BD8` в долях канала — база прозрачного свечения.
  ///
  /// Прозрачные варианты собираются `Color.from`, а не `withValues`:
  /// последний не `const`, а токены темы — константы. Доли считаются
  /// из тех же байтов, что и `Color(0xFF3F6BD8)`, а не округляются руками:
  /// `0.247` вместо `63 / 255` дало бы другой синий.
  static const double _brandRed = 0x3F / 0xFF;
  static const double _brandGreen = 0x6B / 0xFF;
  static const double _brandBlue = 0xD8 / 0xFF;

  /// Светлая тема. Значения — из кита Olamiz 1:1 (D40).
  static const AlgColors light = AlgColors(
    background: Color(0xFFF7F7F5),
    containerLow: Color(0xFFFFFFFF),
    containerHigh: Color(0xFFE9E6E1),
    glass: Color.from(alpha: 0.82, red: 1, green: 1, blue: 1),
    hairline: Color(0xFFEDEBE7),
    onSurface: Color(0xFF1C1B1A),
    onSurfaceVariant: Color(0xFF54575D),
    onSurfaceMuted: Color(0xFF6B6E75),
    onSurfaceDisabled: Color(0xFF8A8D93),
    outline: Color.from(alpha: 0.12, red: 0, green: 0, blue: 0),
    outlineVariant: Color.from(alpha: 0.07, red: 0, green: 0, blue: 0),
    pillBg: Color(0xFFEDEBE7),
    primary: Color(0xFF3F6BD8),
    onPrimary: Color(0xFFFFFFFF),
    accentText: Color(0xFF2C55B8),
    primaryContainer: Color(0xFFDCE6FF),
    primaryDisabled: Color(0xFFCBD8F6),
    onPrimaryDisabled: Color(0xFF4E6394),
    // Light: кнопка остаётся синей, прогресс — светлым просветлением поверх:
    // белая подпись на белёсом треке терялась.
    primaryFillTrack: Color(0xFF3F6BD8),
    primaryFillBar: Color.from(alpha: 0.22, red: 1, green: 1, blue: 1),
    primaryFillGlow: Color(0x00000000),
    success: Color(0xFF177A33),
    onSuccess: Color(0xFFFFFFFF),
    tertiary: Color(0xFFFFC400),
    onTertiary: Color(0xFF1C1B1A),
    error: Color(0xFFC5221F),
    sheetHandle: Color(0xFFA6A9AF),
    scrim: Color(0x66000000),
    fieldDisabled: Color(0xFFF1EFEC),
    shimmerBase: Color(0xFFEDEBE7),
    shimmerHi: Color(0xFFFBFAF8),
    shadow: Color.from(alpha: 0.1, red: 0, green: 0, blue: 0),
    sheetShadow: Color.from(alpha: 0.18, red: 0, green: 0, blue: 0),
    neutral: Color(0xFF000000),
    tint: 0.08,
    tintHi: 0.14,
    tintBorder: 0.22,
    neutralTint: 0.035,
    neutralTintHi: 0.06,
    neutralBorder: 0.12,
  );

  /// Тёмная тема. Значения — из кита Olamiz 1:1 (D40).
  static const AlgColors dark = AlgColors(
    background: Color(0xFF131313),
    containerLow: Color(0xFF1C1B1B),
    containerHigh: Color(0xFF353534),
    glass: Color.from(alpha: 0.45, red: 0.165, green: 0.165, blue: 0.165),
    hairline: Color(0xFF2A2A29),
    onSurface: Color(0xFFE5E2E1),
    onSurfaceVariant: Color(0xFFC5C6D0),
    onSurfaceMuted: Color(0xFF8E909A),
    onSurfaceDisabled: Color(0xFF7A7C84),
    outline: Color(0xFF55575E),
    outlineVariant: Color.from(alpha: 0.08, red: 1, green: 1, blue: 1),
    pillBg: Color.from(alpha: 0.6, red: 0.165, green: 0.165, blue: 0.165),
    primary: Color(0xFF3F6BD8),
    onPrimary: Color(0xFFFFFFFF),
    accentText: Color(0xFFB0C6FF),
    primaryContainer: Color(0xFF2A3E6E),
    primaryDisabled: Color(0xFF2A3E6E),
    onPrimaryDisabled: Color(0xFF7E90BE),
    primaryFillTrack: Color(0xFF26355A),
    primaryFillBar: Color(0xFF3F6BD8),
    primaryFillGlow: Color.from(
      alpha: 0.4,
      red: _brandRed,
      green: _brandGreen,
      blue: _brandBlue,
    ),
    success: Color(0xFF49E183),
    onSuccess: Color(0xFF1C1B1A),
    tertiary: Color(0xFFFFC400),
    onTertiary: Color(0xFF1C1B1A),
    error: Color(0xFFFFB4AB),
    sheetHandle: Color(0xFF6E7076),
    scrim: Color(0x80000000),
    fieldDisabled: Color(0xFF232322),
    shimmerBase: Color(0xFF2A2A29),
    shimmerHi: Color(0xFF343433),
    shadow: Color.from(alpha: 0.45, red: 0, green: 0, blue: 0),
    sheetShadow: Color.from(alpha: 0.5, red: 0, green: 0, blue: 0),
    neutral: Color(0xFFFFFFFF),
    tint: 0.16,
    tintHi: 0.22,
    tintBorder: 0.34,
    neutralTint: 0.05,
    neutralTintHi: 0.09,
    neutralBorder: 0.16,
  );

  // --- Поверхности ---

  /// Фон экрана (L0).
  final Color background;

  /// Фон карточек и оверлеев — непрозрачный.
  final Color containerLow;

  /// Плотная поверхность: сегменты, скелетоны, невыбранные вкладки.
  final Color containerHigh;

  /// Стеклянная подложка L1 — работает в паре с `AlgShapes.blur`.
  final Color glass;

  /// Волосяная линия-разделитель внутри карточек.
  final Color hairline;

  // --- Текст ---

  /// Основной текст и заголовки.
  final Color onSurface;

  /// Вторичный текст.
  final Color onSurfaceVariant;

  /// Приглушённые подписи и заголовки групп.
  final Color onSurfaceMuted;

  /// Текст выключенного элемента.
  final Color onSurfaceDisabled;

  // --- Границы ---

  /// Основная граница интерактивных элементов.
  final Color outline;

  /// Слабая граница карточек и стекла.
  final Color outlineVariant;

  /// Фон пилюли на плоском фоне — невыбранный `FilterPill`.
  final Color pillBg;

  // --- Бренд ---

  /// Синий бренда: основные кнопки, выбранное состояние.
  final Color primary;

  /// Текст и иконки на [primary].
  final Color onPrimary;

  /// Ссылки и акцентный текст на фоне — контрастнее [primary].
  final Color accentText;

  /// Мягкая подложка бренда: акцентные плашки.
  final Color primaryContainer;

  /// Фон выключенной основной кнопки.
  final Color primaryDisabled;

  /// Текст выключенной основной кнопки.
  final Color onPrimaryDisabled;

  /// Трек основной кнопки, пока заливка показывает ожидание (`AppButton.fill`).
  final Color primaryFillTrack;

  /// Полоса заливки поверх [primaryFillTrack]; подпись на ней — [onPrimary].
  final Color primaryFillBar;

  /// Свечение полосы заливки; прозрачный — без свечения.
  final Color primaryFillGlow;

  // --- Семантика ---

  /// Успех: готово, заполнено.
  final Color success;

  /// Текст и иконки на [success].
  final Color onSuccess;

  /// Жёлтый — **только** срок ответа второй стороны (SPEC §7, правило 1):
  /// `WaitBadge` и тон `awaitingOtherSide`. Ни прогресс, ни предупреждение.
  /// Плотная заливка, не тинт.
  final Color tertiary;

  /// Текст и иконки на [tertiary].
  final Color onTertiary;

  /// Ошибка и тупик, из которого есть выход.
  final Color error;

  // --- Служебные ---

  /// Ручка нижнего шита.
  final Color sheetHandle;

  /// Затемнение под модальной поверхностью: шит, диалог.
  ///
  /// В тёмной теме плотнее: там разница между фоном экрана и поверхностью
  /// сама по себе меньше, и слабый скрим перестаёт отделять одно от другого.
  final Color scrim;

  /// Фон выключенного поля ввода.
  final Color fieldDisabled;

  /// База шиммера скелетона.
  final Color shimmerBase;

  /// Блик шиммера скелетона.
  final Color shimmerHi;

  /// Мягкая тень всплывающего `Toast`.
  ///
  /// Теней в ките две, и обе устроены одинаково: чёрные в обеих темах,
  /// различаются только плотностью. Тень — затемнение под элементом, а не
  /// свечение вокруг него. Прозрачность уже внутри токена, поэтому виджету
  /// не нужно знать, светлая тема или тёмная. Эта — самая лёгкая (.10 / .45):
  /// тост всплывает ненадолго и тенью только отделяется от фона.
  final Color shadow;

  /// Тень под краем шита (.18 / .50).
  ///
  /// Плотнее [shadow]: шит держит край постоянно и отделяет модальную
  /// поверхность от экрана под скримом.
  final Color sheetShadow;

  /// База нейтральной шкалы тинтов: чёрный в светлой теме, белый в тёмной.
  ///
  /// Токен вне именованных: в ките нейтральные тинты записаны
  /// как `rgba(0,0,0,…)` и `rgba(255,255,255,…)`, и без явной базы шкалу
  /// пришлось бы считать от [onSurface] — это дало бы другой оттенок.
  final Color neutral;

  // --- Шкала прозрачности ---

  /// Фоновая ступень тинта цветной роли.
  final double tint;

  /// Выделенная ступень тинта цветной роли.
  final double tintHi;

  /// Граничная ступень тинта цветной роли.
  final double tintBorder;

  /// Фоновая ступень нейтрального тинта.
  final double neutralTint;

  /// Выделенная ступень нейтрального тинта.
  final double neutralTintHi;

  /// Граничная ступень нейтрального тинта.
  final double neutralBorder;

  /// Фоновая заливка цветной роли: `primary`, `success`, `error`.
  Color tintOf(Color color) => color.withValues(alpha: tint);

  /// Выделенная заливка цветной роли — выбранное или наведённое состояние.
  Color tintHiOf(Color color) => color.withValues(alpha: tintHi);

  /// Граница цветной роли.
  Color borderOf(Color color) => color.withValues(alpha: tintBorder);

  /// Нейтральная фоновая заливка.
  Color get neutralTintFill => neutral.withValues(alpha: neutralTint);

  /// Нейтральная выделенная заливка.
  Color get neutralTintHiFill => neutral.withValues(alpha: neutralTintHi);

  /// Нейтральная граница.
  Color get neutralBorderColor => neutral.withValues(alpha: neutralBorder);

  @override
  List<Object?> get props => <Object?>[
    type,
    background,
    containerLow,
    containerHigh,
    glass,
    hairline,
    onSurface,
    onSurfaceVariant,
    onSurfaceMuted,
    onSurfaceDisabled,
    outline,
    outlineVariant,
    pillBg,
    primary,
    onPrimary,
    accentText,
    primaryContainer,
    primaryDisabled,
    onPrimaryDisabled,
    primaryFillTrack,
    primaryFillBar,
    primaryFillGlow,
    success,
    onSuccess,
    tertiary,
    onTertiary,
    error,
    sheetHandle,
    scrim,
    fieldDisabled,
    shimmerBase,
    shimmerHi,
    shadow,
    sheetShadow,
    neutral,
    tint,
    tintHi,
    tintBorder,
    neutralTint,
    neutralTintHi,
    neutralBorder,
  ];

  @override
  AlgColors copyWith({
    Color? background,
    Color? containerLow,
    Color? containerHigh,
    Color? glass,
    Color? hairline,
    Color? onSurface,
    Color? onSurfaceVariant,
    Color? onSurfaceMuted,
    Color? onSurfaceDisabled,
    Color? outline,
    Color? outlineVariant,
    Color? pillBg,
    Color? primary,
    Color? onPrimary,
    Color? accentText,
    Color? primaryContainer,
    Color? primaryDisabled,
    Color? onPrimaryDisabled,
    Color? primaryFillTrack,
    Color? primaryFillBar,
    Color? primaryFillGlow,
    Color? success,
    Color? onSuccess,
    Color? tertiary,
    Color? onTertiary,
    Color? error,
    Color? sheetHandle,
    Color? scrim,
    Color? fieldDisabled,
    Color? shimmerBase,
    Color? shimmerHi,
    Color? shadow,
    Color? sheetShadow,
    Color? neutral,
    double? tint,
    double? tintHi,
    double? tintBorder,
    double? neutralTint,
    double? neutralTintHi,
    double? neutralBorder,
  }) => AlgColors(
    background: background ?? this.background,
    containerLow: containerLow ?? this.containerLow,
    containerHigh: containerHigh ?? this.containerHigh,
    glass: glass ?? this.glass,
    hairline: hairline ?? this.hairline,
    onSurface: onSurface ?? this.onSurface,
    onSurfaceVariant: onSurfaceVariant ?? this.onSurfaceVariant,
    onSurfaceMuted: onSurfaceMuted ?? this.onSurfaceMuted,
    onSurfaceDisabled: onSurfaceDisabled ?? this.onSurfaceDisabled,
    outline: outline ?? this.outline,
    outlineVariant: outlineVariant ?? this.outlineVariant,
    pillBg: pillBg ?? this.pillBg,
    primary: primary ?? this.primary,
    onPrimary: onPrimary ?? this.onPrimary,
    accentText: accentText ?? this.accentText,
    primaryContainer: primaryContainer ?? this.primaryContainer,
    primaryDisabled: primaryDisabled ?? this.primaryDisabled,
    onPrimaryDisabled: onPrimaryDisabled ?? this.onPrimaryDisabled,
    primaryFillTrack: primaryFillTrack ?? this.primaryFillTrack,
    primaryFillBar: primaryFillBar ?? this.primaryFillBar,
    primaryFillGlow: primaryFillGlow ?? this.primaryFillGlow,
    success: success ?? this.success,
    onSuccess: onSuccess ?? this.onSuccess,
    tertiary: tertiary ?? this.tertiary,
    onTertiary: onTertiary ?? this.onTertiary,
    error: error ?? this.error,
    sheetHandle: sheetHandle ?? this.sheetHandle,
    scrim: scrim ?? this.scrim,
    fieldDisabled: fieldDisabled ?? this.fieldDisabled,
    shimmerBase: shimmerBase ?? this.shimmerBase,
    shimmerHi: shimmerHi ?? this.shimmerHi,
    shadow: shadow ?? this.shadow,
    sheetShadow: sheetShadow ?? this.sheetShadow,
    neutral: neutral ?? this.neutral,
    tint: tint ?? this.tint,
    tintHi: tintHi ?? this.tintHi,
    tintBorder: tintBorder ?? this.tintBorder,
    neutralTint: neutralTint ?? this.neutralTint,
    neutralTintHi: neutralTintHi ?? this.neutralTintHi,
    neutralBorder: neutralBorder ?? this.neutralBorder,
  );

  @override
  AlgColors lerp(covariant AlgColors? other, double t) {
    if (other == null) return this;

    return AlgColors(
      background: _color(background, other.background, t),
      containerLow: _color(containerLow, other.containerLow, t),
      containerHigh: _color(containerHigh, other.containerHigh, t),
      glass: _color(glass, other.glass, t),
      hairline: _color(hairline, other.hairline, t),
      onSurface: _color(onSurface, other.onSurface, t),
      onSurfaceVariant: _color(onSurfaceVariant, other.onSurfaceVariant, t),
      onSurfaceMuted: _color(onSurfaceMuted, other.onSurfaceMuted, t),
      onSurfaceDisabled: _color(onSurfaceDisabled, other.onSurfaceDisabled, t),
      outline: _color(outline, other.outline, t),
      outlineVariant: _color(outlineVariant, other.outlineVariant, t),
      pillBg: _color(pillBg, other.pillBg, t),
      primary: _color(primary, other.primary, t),
      onPrimary: _color(onPrimary, other.onPrimary, t),
      accentText: _color(accentText, other.accentText, t),
      primaryContainer: _color(primaryContainer, other.primaryContainer, t),
      primaryDisabled: _color(primaryDisabled, other.primaryDisabled, t),
      onPrimaryDisabled: _color(onPrimaryDisabled, other.onPrimaryDisabled, t),
      primaryFillTrack: _color(primaryFillTrack, other.primaryFillTrack, t),
      primaryFillBar: _color(primaryFillBar, other.primaryFillBar, t),
      primaryFillGlow: _color(primaryFillGlow, other.primaryFillGlow, t),
      success: _color(success, other.success, t),
      onSuccess: _color(onSuccess, other.onSuccess, t),
      tertiary: _color(tertiary, other.tertiary, t),
      onTertiary: _color(onTertiary, other.onTertiary, t),
      error: _color(error, other.error, t),
      sheetHandle: _color(sheetHandle, other.sheetHandle, t),
      scrim: _color(scrim, other.scrim, t),
      fieldDisabled: _color(fieldDisabled, other.fieldDisabled, t),
      shimmerBase: _color(shimmerBase, other.shimmerBase, t),
      shimmerHi: _color(shimmerHi, other.shimmerHi, t),
      shadow: _color(shadow, other.shadow, t),
      sheetShadow: _color(sheetShadow, other.sheetShadow, t),
      neutral: _color(neutral, other.neutral, t),
      tint: _scale(tint, other.tint, t),
      tintHi: _scale(tintHi, other.tintHi, t),
      tintBorder: _scale(tintBorder, other.tintBorder, t),
      neutralTint: _scale(neutralTint, other.neutralTint, t),
      neutralTintHi: _scale(neutralTintHi, other.neutralTintHi, t),
      neutralBorder: _scale(neutralBorder, other.neutralBorder, t),
    );
  }

  /// `Color.lerp` возвращает null только когда оба цвета null — здесь такого
  /// не бывает, но `!` запрещён линтом, поэтому падаем на исходное значение.
  static Color _color(Color a, Color b, double t) => Color.lerp(a, b, t) ?? a;

  static double _scale(double a, double b, double t) =>
      lerpDouble(a, b, t) ?? a;
}
