import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ui_kit/theme/alg_colors.dart';
import 'package:ui_kit/theme/alg_shapes.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Темы приложения: светлая и тёмная из токенов кита.
///
/// Material-компоненты здесь темизируются по минимуму и намеренно: у кита
/// на каждый случай свой виджет. Тема нужна ради того, что рисует сам
/// фреймворк: фон `Scaffold`, курсор и выделение текста, цвет `Icon` и `Text`
/// по умолчанию, скрим и ручка нижнего шита. Экраны предпроекта на голом
/// Material (D23) получают отсюда цвета и шрифты кита; запрет голых
/// Material-виджетов в `tool/check_ui_kit.dart` включается с первым экраном
/// по дизайну (D40).
abstract final class AlgTheme {
  /// Обе темы собираются по разу на процесс: `ThemeData` неизменяем, а
  /// `MaterialApp` и галерея дёргают их на каждый build.
  static final ThemeData _light = _build(AlgColors.light, Brightness.light);
  static final ThemeData _dark = _build(AlgColors.dark, Brightness.dark);

  /// Светлая тема.
  static ThemeData light() => _light;

  /// Тёмная тема.
  static ThemeData dark() => _dark;

  /// Оформление системных панелей для edge-to-edge: панели прозрачны,
  /// контент рисуется под ними, иконки читаются на фоне темы.
  ///
  /// Живёт в ките, а не на экране: `Colors.transparent` вне кита запрещён
  /// (`tool/check_ui_kit.dart`).
  ///
  /// [brightness] — яркость **темы**, не панели. В light иконки тёмные,
  /// в dark светлые; `statusBarBrightness` — параметр iOS и означает яркость
  /// подложки, поэтому совпадает с темой, а не инвертируется.
  static SystemUiOverlayStyle overlayStyle(Brightness brightness) {
    final isLight = brightness == Brightness.light;
    final icons = isLight ? Brightness.dark : Brightness.light;

    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: icons,
      statusBarBrightness: brightness,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: icons,
      systemNavigationBarDividerColor: Colors.transparent,
      // Android сам подкладывает полупрозрачный скрим под кнопки навигации,
      // если этого не запретить, — и «прозрачная» панель перестаёт быть
      // прозрачной ровно там, где свечение доходит до низа экрана.
      systemNavigationBarContrastEnforced: false,
    );
  }

  static ThemeData _build(AlgColors colors, Brightness brightness) {
    final textTheme = _textTheme(colors);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: _colorScheme(colors, brightness),
      extensions: <ThemeExtension<dynamic>>[colors],
      textTheme: textTheme,
      scaffoldBackgroundColor: colors.background,
      canvasColor: colors.background,
      dividerColor: colors.hairline,
      iconTheme: IconThemeData(color: colors.onSurface, size: AlgShapes.iconSm),
      splashFactory: InkSparkle.splashFactory,
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: colors.primary,
        selectionColor: colors.tintHiOf(colors.primary),
        selectionHandleColor: colors.primary,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colors.containerLow,
        surfaceTintColor: Colors.transparent,
        modalBarrierColor: colors.neutral.withValues(alpha: 0.4),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AlgShapes.radiusSheet),
          ),
        ),
      ),
    );
  }

  /// `ColorScheme` — для того, что рисует сам Material: скрим, выделение,
  /// системные диалоги. Роли кита богаче, поэтому часть слотов повторяет
  /// соседние: единственный источник цвета — [AlgColors].
  static ColorScheme _colorScheme(AlgColors colors, Brightness brightness) =>
      ColorScheme(
        brightness: brightness,
        primary: colors.primary,
        onPrimary: colors.onPrimary,
        primaryContainer: colors.primaryContainer,
        onPrimaryContainer: colors.onSurface,
        secondary: colors.success,
        onSecondary: colors.onSuccess,
        tertiary: colors.tertiary,
        onTertiary: colors.onTertiary,
        error: colors.error,
        onError: colors.onPrimary,
        surface: colors.containerLow,
        onSurface: colors.onSurface,
        surfaceContainerHighest: colors.containerHigh,
        onSurfaceVariant: colors.onSurfaceVariant,
        outline: colors.outline,
        outlineVariant: colors.outlineVariant,
      );

  /// Слоты Material заполнены ближайшими стилями кита: `Text` без явного стиля
  /// не должен рисоваться системным шрифтом.
  static TextTheme _textTheme(AlgColors colors) => TextTheme(
    displayLarge: AlgTypography.display,
    displayMedium: AlgTypography.display,
    displaySmall: AlgTypography.display,
    headlineLarge: AlgTypography.h1,
    headlineMedium: AlgTypography.h1,
    headlineSmall: AlgTypography.h2,
    titleLarge: AlgTypography.h2,
    titleMedium: AlgTypography.rowTitle,
    titleSmall: AlgTypography.chip,
    bodyLarge: AlgTypography.body,
    bodyMedium: AlgTypography.row,
    bodySmall: AlgTypography.caption,
    labelLarge: AlgTypography.button,
    labelMedium: AlgTypography.label,
    labelSmall: AlgTypography.hint,
  ).apply(bodyColor: colors.onSurface, displayColor: colors.onSurface);
}
