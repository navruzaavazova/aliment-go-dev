import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/gallery.dart';
import 'package:ui_kit/ui_kit.dart';

void main() {
  // Галерея красит себя сама, поэтому `pumpKit` с его темой здесь не нужен:
  // MaterialApp — только ради Navigator и локализации.
  Future<void> pumpGallery(
    WidgetTester tester, {
    ThemeMode themeMode = ThemeMode.light,
    ValueChanged<ThemeMode>? onThemeModeChanged,
  }) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('ru'),
        home: UiKitGalleryScreen(
          themeMode: themeMode,
          onThemeModeChanged: onThemeModeChanged,
        ),
      ),
    );
    await tester.pump();
  }

  Color backgroundOf(WidgetTester tester) =>
      tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor ??
      const Color(0x00000000);

  group('UiKitGalleryScreen', () {
    testWidgets('открывается в светлой теме и показывает токены', (
      tester,
    ) async {
      await pumpGallery(tester);

      expect(find.text('Кит alimentgo'), findsOneWidget);
      expect(find.text('ТЕМА'), findsOneWidget);
      expect(find.text('containerHigh'), findsOneWidget);
      // primary встречается дважды: плитка цвета и строка шкалы тинтов.
      expect(find.text('primary'), findsNWidgets(2));
      expect(backgroundOf(tester), AlgColors.light.background);
    });

    testWidgets('секции листаются: ниже темы лежат кнопки', (tester) async {
      await pumpGallery(tester);

      await tester.scrollUntilVisible(find.text('КНОПКИ'), 400);

      expect(find.text('КНОПКИ'), findsOneWidget);
      expect(find.text('Разобрать ситуацию'), findsWidgets);
    });

    testWidgets('переключатель красит галерею и отдаёт выбор наружу', (
      tester,
    ) async {
      final selected = <ThemeMode>[];

      await pumpGallery(tester, onThemeModeChanged: selected.add);

      await tester.tap(find.text('Тёмная'));
      await tester.pump();

      expect(selected, <ThemeMode>[ThemeMode.dark]);
      expect(backgroundOf(tester), AlgColors.dark.background);
    });

    testWidgets('без обработчика снаружи переключение всё равно работает', (
      tester,
    ) async {
      await pumpGallery(tester);

      await tester.tap(find.text('Тёмная'));
      await tester.pump();

      expect(backgroundOf(tester), AlgColors.dark.background);
    });

    for (final (String name, ThemeMode mode) in <(String, ThemeMode)>[
      ('светлой', ThemeMode.light),
      ('тёмной', ThemeMode.dark),
    ]) {
      testWidgets('смоук в $name теме: все секции до конца без ошибок', (
        tester,
      ) async {
        await pumpGallery(tester, themeMode: mode);

        for (final title in <String>[
          'КНОПКИ',
          'ПОЛЯ, ЧИПЫ, КОНТРОЛЫ',
          'ПОЛЯ АНКЕТЫ',
          'СПИСКИ',
          'СТАТУСЫ',
          'БЛОКИ КАРКАСА',
          'СПЕЦБЛОКИ (AG-0037)',
          'СПРАВКА В ШАГЕ (AG-0047)',
          'ОБРАТНАЯ СВЯЗЬ',
          'НАВИГАЦИЯ',
        ]) {
          // У каждого поля ввода свой `Scrollable` — листаем именно список.
          await tester.scrollUntilVisible(
            find.text(title),
            400,
            scrollable: find.byType(Scrollable).first,
          );
          expect(find.text(title), findsOneWidget, reason: title);
        }

        expect(tester.takeException(), isNull);
      });
    }
  });
}
