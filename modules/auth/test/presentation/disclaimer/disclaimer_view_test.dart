import 'package:auth/presentation/disclaimer/disclaimer_view.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../support/auth_harness.dart';
import '../../support/pump_auth.dart';

void main() {
  late AuthHarness harness;

  setUpAll(() => registerFallbackValue(const EmptyUseCaseParams()));

  setUp(() async => harness = await AuthHarness.setUp());
  tearDown(() => harness.dispose());

  const accept = 'Принять и продолжить';
  const lawyer = 'Понимаю, что приложение не заменяет юриста';
  const adult = 'Мне есть 18 лет, я взыскатель алиментов';

  AppButton acceptButton(WidgetTester tester) =>
      tester.widget<AppButton>(find.widgetWithText(AppButton, accept));

  AppButton haveAccountButton(WidgetTester tester) => tester.widget<AppButton>(
    find.widgetWithText(AppButton, 'У меня уже есть аккаунт'),
  );

  Future<void> checkBoth(WidgetTester tester) async {
    await tester.tap(find.text(lawyer));
    await tester.tap(find.text(adult));
    await tester.pump();
  }

  testWidgets('тексты S0 — из пакета дизайна', (tester) async {
    await harness.pumpDisclaimer(tester);

    expect(find.text('Прежде чем начать'), findsOneWidget);
    expect(find.text('AlimentGo'), findsOneWidget);
    expect(find.text('ВЗЫСКАНИЕ АЛИМЕНТОВ'), findsOneWidget);
    expect(find.text('Анкета — 5 шагов'), findsOneWidget);
    expect(find.text('Ситуация своими словами'), findsOneWidget);
    expect(find.text('План и документы'), findsOneWidget);
    expect(find.text(lawyer), findsOneWidget);
    expect(find.text(adult), findsOneWidget);
  });

  testWidgets('кнопка выключена, пока не отмечены обе строки', (tester) async {
    await harness.pumpDisclaimer(tester);

    expect(acceptButton(tester).isEnabled, isFalse);

    await tester.tap(find.text(lawyer));
    await tester.pump();
    expect(acceptButton(tester).isEnabled, isFalse);

    await tester.tap(find.text(adult));
    await tester.pump();
    expect(acceptButton(tester).isEnabled, isTrue);
  });

  for (final (bool isFirst, String route) in <(bool, String)>[
    (true, 'intake'),
    (false, 'start'),
  ]) {
    testWidgets('принять (первое согласие: $isFirst) — $route', (tester) async {
      when(() => harness.mocks.acceptDisclaimer(any()))
          .thenAnswer((_) async => Result.success(isFirst));
      await harness.pumpDisclaimer(tester);

      await checkBoth(tester);
      await tester.tap(find.text(accept));
      // Кнопка остаётся в загрузке до ухода с экрана — спиннер не даст
      // дереву успокоиться, поэтому два кадра, а не pumpAndSettle.
      await tester.pump();
      await tester.pump();

      expect(harness.disclaimerRouter.calls, <String>[route]);
      expect(acceptButton(tester).isLoading, isTrue);
    });
  }

  testWidgets('«У меня уже есть аккаунт» — выключена без отметок', (
    tester,
  ) async {
    await harness.pumpDisclaimer(tester);

    expect(haveAccountButton(tester).isEnabled, isFalse);
    await checkBoth(tester);
    expect(haveAccountButton(tester).isEnabled, isTrue);
  });

  testWidgets('«У меня уже есть аккаунт» — согласие и вход', (tester) async {
    when(() => harness.mocks.acceptDisclaimer(any()))
        .thenAnswer((_) async => const Result.success(true));
    await harness.pumpDisclaimer(tester);

    await checkBoth(tester);
    await tester.tap(find.text('У меня уже есть аккаунт'));
    await tester.pump();
    await tester.pump();

    expect(harness.disclaimerRouter.calls, <String>['login']);
    verify(() => harness.mocks.acceptDisclaimer(any())).called(1);
  });

  testWidgets('согласие не записалось — тост, экран остаётся', (tester) async {
    when(() => harness.mocks.acceptDisclaimer(any())).thenAnswer(
      (_) async =>
          Result.failure(UnhandledFailure(Exception('x'), StackTrace.empty)),
    );
    await harness.pumpDisclaimer(tester);

    await checkBoth(tester);
    await tester.tap(find.text(accept));
    await tester.pump();

    expect(
      find.text('Не удалось сохранить согласие. Попробуйте ещё раз'),
      findsOneWidget,
    );
    expect(harness.disclaimerRouter.calls, isEmpty);
    expect(acceptButton(tester).isEnabled, isTrue);

    // Тост уходит сам — таймер не должен пережить тест.
    await tester.pump(Toast.displayDuration);
    await tester.pumpAndSettle();
  });

  testWidgets('ссылка на политику открывает её', (tester) async {
    await harness.pumpDisclaimer(tester);

    await tester.tap(find.byType(LinkedText));

    expect(harness.disclaimerRouter.calls, <String>['policy']);
  });

  testWidgets('отметки не переживают пересоздание экрана', (tester) async {
    await harness.pumpDisclaimer(tester);
    await checkBoth(tester);
    expect(acceptButton(tester).isEnabled, isTrue);

    // Экран снят целиком — как при перезапуске приложения.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await harness.pumpDisclaimer(tester);

    expect(acceptButton(tester).isEnabled, isFalse);
  });

  for (final (String name, Size size, double scale) in <(String, Size, double)>[
    ('360 × 640', authNarrowSize, 1),
    ('360 × 640 и крупный шрифт', authNarrowSize, 1.3),
    ('402 × 874 и крупный шрифт', authSurfaceSize, 1.3),
  ]) {
    testWidgets('$name — без overflow, кнопка и подпись на месте', (
      tester,
    ) async {
      await harness.pumpDisclaimer(tester, surfaceSize: size, textScale: scale);

      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.byType(LinkedText));
      expect(find.byType(LinkedText).hitTestable(), findsOneWidget);
    });
  }

  testWidgets('вид — стартовый экран, а не каркас со шапкой', (tester) async {
    await harness.pumpDisclaimer(tester);

    expect(find.byType(DisclaimerView), findsOneWidget);
    expect(find.byType(ScreenHeader), findsNothing);
  });
}
