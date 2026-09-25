import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:turn/domain/entities/cancel_outcome.dart';
import 'package:turn/domain/entities/turn_poll_event.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/turn_harness.dart';

void main() {
  late TurnHarness harness;

  setUp(() async => harness = await TurnHarness.setUp());

  Finder button(String label) => find.widgetWithText(AppButton, label);

  testWidgets('ожидание: скелет, подпись и «Отменить»', (tester) async {
    await harness.pump(tester);

    expect(find.byType(PlanSkeleton), findsOneWidget);
    expect(
      find.text(
        'Обычно до 20 секунд. Можно закрыть экран — результат сохранится.',
      ),
      findsOneWidget,
    );
    expect(button('Отменить'), findsOneWidget);
    // Стадий разбора на экране нет — подписей под `stage` не существует (Q33).
    expect(find.byType(StepProgress), findsNothing);
    expect(find.text('Идёт разбор'), findsNothing);
  });

  testWidgets('«дольше обычного»: заголовок, текст и два действия', (
    tester,
  ) async {
    harness.whenPoll(<TurnPollEvent>[TurnHarness.progress(isSlow: true)]);

    await harness.pump(tester);

    expect(find.text('Идёт разбор'), findsOneWidget);
    expect(button('Ждать и получить уведомление'), findsOneWidget);
    expect(button('Повторить сейчас'), findsOneWidget);
    expect(button('Отменить'), findsOneWidget);
    // Скелет никуда не девается: ход продолжается.
    expect(find.byType(PlanSkeleton), findsOneWidget);
  });

  testWidgets('ошибка: «Повторить» и «Вернуться к делу»', (tester) async {
    harness.whenPoll(<TurnPollEvent>[const TurnConnectionLost()]);

    await harness.pump(tester);

    expect(find.text('Не удалось получить план'), findsOneWidget);
    expect(find.byType(EmptyState), findsOneWidget);
    expect(find.text('Повторить'), findsOneWidget);
    expect(find.text('Вернуться к делу'), findsOneWidget);
    expect(
      find.text('Анкета и описание сохранены — заполнять заново не придётся'),
      findsOneWidget,
    );
    expect(find.byType(PlanSkeleton), findsNothing);
  });

  testWidgets('хода нет: остаётся только «Вернуться к делу»', (tester) async {
    harness.whenPoll(<TurnPollEvent>[const TurnMissing()]);

    await harness.pump(tester);

    expect(find.text('Вернуться к делу'), findsOneWidget);
    expect(find.text('Повторить'), findsNothing);
  });

  testWidgets('«Отменить» уводит на дело', (tester) async {
    when(() => harness.mocks.cancelTurn(any())).thenAnswer(
      (_) async => Result<AppFailure, CancelOutcome>.success(
        TurnCancelled(TurnHarness.turn(status: TurnStatus.cancelled)),
      ),
    );
    await harness.pump(tester);

    await tester.tap(button('Отменить'));
    await tester.pump();

    expect(harness.router.caseCalls, 1);
    expect(harness.router.results, isEmpty);
  });

  testWidgets('ход успел закончиться — «Отменить» ведёт на результат', (
    tester,
  ) async {
    when(() => harness.mocks.cancelTurn(any())).thenAnswer(
      (_) async => const Result<AppFailure, CancelOutcome>.success(
        TurnAlreadyFinished(TurnStatus.ready),
      ),
    );
    await harness.pump(tester);

    await tester.tap(button('Отменить'));
    await tester.pump();

    expect(harness.router.results, <TurnStatus>[TurnStatus.ready]);
    expect(harness.router.caseCalls, isZero);
  });

  testWidgets('«Отменить» без сети — тост, экран на месте', (tester) async {
    when(() => harness.mocks.cancelTurn(any())).thenAnswer(
      (_) async => const Result<AppFailure, CancelOutcome>.failure(
        NoConnectionFailure(),
      ),
    );
    await harness.pump(tester);

    await tester.tap(button('Отменить'));
    await tester.pump();

    expect(find.text('Нет сети. Проверьте подключение'), findsOneWidget);
    expect(harness.router.caseCalls, isZero);
    expect(find.byType(PlanSkeleton), findsOneWidget);
  });

  testWidgets('«Ждать» уводит на дело, ход не отменяется', (tester) async {
    harness.whenPoll(<TurnPollEvent>[TurnHarness.progress(isSlow: true)]);
    await harness.pump(tester);

    await tester.tap(button('Ждать и получить уведомление'));
    await tester.pump();

    expect(harness.router.caseCalls, 1);
    verifyNever(() => harness.mocks.cancelTurn(any()));
  });

  testWidgets('итог хода уводит на результат', (tester) async {
    harness.whenPoll(<TurnPollEvent>[
      TurnFinished(TurnHarness.turn(status: TurnStatus.needInfo)),
    ]);

    await harness.pump(tester);

    expect(harness.router.results, <TurnStatus>[TurnStatus.needInfo]);
    expect(harness.router.resultTurnIds, <String>[TurnHarness.turnId]);
  });

  testWidgets('крупный шрифт: ничего не переполняется', (tester) async {
    harness.whenPoll(<TurnPollEvent>[TurnHarness.progress(isSlow: true)]);

    await harness.pump(tester, textScale: 1.6);

    expect(tester.takeException(), isNull);
  });

  testWidgets('маленький экран: ничего не переполняется', (tester) async {
    harness.whenPoll(<TurnPollEvent>[TurnHarness.progress(isSlow: true)]);

    await harness.pump(tester, surfaceSize: const Size(360, 640));

    expect(tester.takeException(), isNull);
  });
}
