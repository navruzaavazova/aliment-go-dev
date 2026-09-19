import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

void main() {
  group('AlgTheme', () {
    test('светлая тема несёт светлые токены', () {
      final theme = AlgTheme.light();

      expect(theme.extension<AlgColors>(), AlgColors.light);
      expect(theme.brightness, Brightness.light);
      expect(theme.scaffoldBackgroundColor, AlgColors.light.background);
    });

    test('тёмная тема несёт тёмные токены', () {
      final theme = AlgTheme.dark();

      expect(theme.extension<AlgColors>(), AlgColors.dark);
      expect(theme.brightness, Brightness.dark);
      expect(theme.scaffoldBackgroundColor, AlgColors.dark.background);
    });

    group('overlayStyle', () {
      test('панели прозрачны в обеих темах', () {
        for (final Brightness brightness in Brightness.values) {
          final style = AlgTheme.overlayStyle(brightness);

          expect(style.statusBarColor?.a, 0);
          expect(style.systemNavigationBarColor?.a, 0);
          expect(style.systemNavigationBarDividerColor?.a, 0);
          // Скрим Android под кнопками навигации сводит прозрачность на нет.
          expect(style.systemNavigationBarContrastEnforced, isFalse);
        }
      });

      test('иконки читаются на фоне темы', () {
        final light = AlgTheme.overlayStyle(Brightness.light);
        final dark = AlgTheme.overlayStyle(Brightness.dark);

        expect(light.statusBarIconBrightness, Brightness.dark);
        expect(light.systemNavigationBarIconBrightness, Brightness.dark);
        expect(dark.statusBarIconBrightness, Brightness.light);
        expect(dark.systemNavigationBarIconBrightness, Brightness.light);
      });

      test('statusBarBrightness на iOS следует теме, а не иконкам', () {
        // Параметр означает яркость подложки: инверсия здесь — частая ошибка,
        // которая гасит иконки статус-бара именно на iOS.
        expect(
          AlgTheme.overlayStyle(Brightness.light).statusBarBrightness,
          Brightness.light,
        );
        expect(
          AlgTheme.overlayStyle(Brightness.dark).statusBarBrightness,
          Brightness.dark,
        );
      });
    });

    test('текстовые слоты Material заполнены стилями кита', () {
      final textTheme = AlgTheme.light().textTheme;

      expect(textTheme.bodyLarge?.fontSize, AlgTypography.body.fontSize);
      expect(textTheme.bodyLarge?.fontFamily, contains('Inter'));
      expect(textTheme.headlineLarge?.fontFamily, contains('Manrope'));
      expect(textTheme.bodyLarge?.color, AlgColors.light.onSurface);
    });
  });

  group('context.alg', () {
    testWidgets('отдаёт токены темы', (tester) async {
      late AlgColors captured;

      await tester.pumpWidget(
        MaterialApp(
          theme: AlgTheme.dark(),
          home: Builder(
            builder: (context) {
              captured = context.alg;

              return const SizedBox.shrink();
            },
          ),
        ),
      );

      expect(captured, AlgColors.dark);
    });

    testWidgets('без расширения в теме падает на светлый набор', (
      tester,
    ) async {
      late AlgColors captured;

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: Builder(
            builder: (context) {
              captured = context.alg;

              return const SizedBox.shrink();
            },
          ),
        ),
      );

      expect(captured, AlgColors.light);
    });
  });
}
