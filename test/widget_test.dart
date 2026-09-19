import 'dart:async';

import 'package:alimentgo/alimentgo_app.dart';
import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

void main() {
  group('AlimentgoApp', () {
    testWidgets('приложение рендерит пустой экран на ru со словарём', (
      tester,
    ) async {
      await tester.pumpWidget(const AlimentgoApp());

      final context = tester.element(find.byType(Scaffold));

      expect(Localizations.localeOf(context), const Locale('ru'));
      expect(context.locale.commonRetry, 'Повторить');
    });

    testWidgets('чужая локаль устройства уходит на ru', (tester) async {
      tester.platformDispatcher.localesTestValue = const [Locale('en', 'US')];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);

      await tester.pumpWidget(const AlimentgoApp());

      final context = tester.element(find.byType(Scaffold));

      expect(Localizations.localeOf(context), const Locale('ru'));
    });

    for (final (Brightness brightness, AlgColors colors)
        in <(Brightness, AlgColors)>[
          (Brightness.light, AlgColors.light),
          (Brightness.dark, AlgColors.dark),
        ]) {
      testWidgets('тема кита следует системе — ${brightness.name}', (
        tester,
      ) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

        await tester.pumpWidget(const AlimentgoApp());

        final context = tester.element(find.byType(Scaffold));

        expect(context.alg, colors);
        expect(Theme.of(context).scaffoldBackgroundColor, colors.background);
      });
    }

    for (final brightness in Brightness.values) {
      testWidgets('статус-бар под яркость темы — ${brightness.name}', (
        tester,
      ) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

        await tester.pumpWidget(const AlimentgoApp());

        final region = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
          find.byType(AnnotatedRegion<SystemUiOverlayStyle>).first,
        );

        expect(region.value, AlgTheme.overlayStyle(brightness));
      });
    }

    testWidgets('navigatorKey встаёт на корневой Navigator', (tester) async {
      // Дебаг-оверлей и HTTP-инспектор ходят мимо навигации приложения,
      // этим ключом — отвалиться это может молча, здесь ловится.
      final navigatorKey = GlobalKey<NavigatorState>();

      await tester.pumpWidget(AlimentgoApp(navigatorKey: navigatorKey));

      expect(navigatorKey.currentState, isNotNull);
    });

    testWidgets('builder оборачивает приложение', (tester) async {
      await tester.pumpWidget(
        AlimentgoApp(
          builder: (context, child) => Column(
            children: [
              const Text('оверлей'),
              Expanded(child: child!),
            ],
          ),
        ),
      );

      expect(find.text('оверлей'), findsOneWidget);
      expect(find.byType(Scaffold), findsOneWidget);
    });
  });

  group('AppRoot', () {
    for (final (Brightness brightness, AlgColors colors)
        in <(Brightness, AlgColors)>[
          (Brightness.light, AlgColors.light),
          (Brightness.dark, AlgColors.dark),
        ]) {
      testWidgets('пока DI поднимается — фон темы (${brightness.name})', (
        tester,
      ) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

        await tester.pumpWidget(AppRoot(app: Completer<Widget>().future));

        expect(
          tester.widget<ColoredBox>(find.byType(ColoredBox)).color,
          colors.background,
        );
      });
    }

    testWidgets('до готовности DI — пустой экран, потом приложение', (
      tester,
    ) async {
      final app = Completer<Widget>();

      await tester.pumpWidget(AppRoot(app: app.future));
      expect(find.byType(MaterialApp), findsNothing);

      app.complete(const AlimentgoApp());
      await tester.pumpAndSettle();

      expect(find.byType(MaterialApp), findsOneWidget);
    });

    testWidgets('рестарт не удался — экран сбоя, а не пустота', (tester) async {
      final app = Completer<Widget>();

      await tester.pumpWidget(AppRoot(app: app.future));
      app.completeError(Exception('DI не поднялся'), StackTrace.empty);
      await tester.pumpAndSettle();

      expect(find.byType(MaterialApp), findsNothing);
      expect(
        find.textContaining('Не удалось перезапустить приложение'),
        findsOneWidget,
      );
    });
  });
}
