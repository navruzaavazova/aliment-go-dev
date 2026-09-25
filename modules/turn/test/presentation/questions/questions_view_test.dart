import 'dart:async';

import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:turn/domain/entities/answer_choice.dart';
import 'package:turn/domain/entities/question_round_outcome.dart';
import 'package:turn/domain/failures/questions_unavailable_failure.dart';
import 'package:turn/domain/usecases/submit_answers_use_case.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../support/questions_fixture.dart';
import '../../support/questions_harness.dart';

void main() {
  late QuestionsHarness harness;

  setUp(() async => harness = await QuestionsHarness.setUp());

  AppButton continueButton(WidgetTester tester) =>
      tester.widget<AppButton>(find.widgetWithText(AppButton, 'Продолжить'));

  testWidgets('загрузка — спиннер', (tester) async {
    harness.whenLoad(
      Completer<Result<AppFailure, QuestionRoundOutcome>>().future,
    );

    await harness.pump(tester, settle: false);

    expect(find.byType(Spinner), findsOneWidget);
    expect(find.byType(QuestionCard), findsNothing);
  });

  testWidgets('раунд: шапка, баннер, карточка на вопрос', (tester) async {
    await harness.pump(tester);

    expect(find.text('Уточнение 2 из 3'), findsOneWidget);
    expect(find.text('Ответы уточняют план'), findsOneWidget);
    expect(find.byType(InfoBanner), findsOneWidget);
    expect(find.byType(QuestionCard), findsNWidgets(3));
    expect(
      tester.widget<ScreenHeader>(find.byType(ScreenHeader)).progress,
      closeTo(2 / 3, 0.001),
    );
  });

  testWidgets('вариант unknown из банка не дублирует ссылку «Не знаю»', (
    tester,
  ) async {
    await harness.pump(tester);

    final card = tester.widget<QuestionCard>(find.byType(QuestionCard).first);
    expect(card.options.map((option) => option.label), [
      'Да, официально',
      'Нет',
    ]);
  });

  testWidgets('«Продолжить» — только когда отвечено всё; ответы уходят', (
    tester,
  ) async {
    when(() => harness.mocks.submit(any()))
        .thenAnswer((_) async => const Result.success('turn-2'));
    await harness.pump(tester);

    expect(continueButton(tester).isEnabled, isFalse);

    await tester.tap(find.text('Да, официально'));
    await tester.pump();
    for (var i = 0; i < 2; i++) {
      await tester.ensureVisible(find.text('Не знаю').last);
      await tester.tap(find.text('Не знаю').last);
      await tester.pump();
    }

    expect(continueButton(tester).isEnabled, isFalse);

    // Вторая карточка — multi: отметка варианта вместо «Не знаю».
    await tester.ensureVisible(find.text('Не объявлял розыск'));
    await tester.tap(find.text('Не объявлял розыск'));
    await tester.pump();

    expect(continueButton(tester).isEnabled, isTrue);

    await tester.tap(find.text('Продолжить'));
    await tester.pumpAndSettle();

    expect(harness.router.turns, ['turn-2']);
    verify(
      () => harness.mocks.submit(
        SubmitAnswersParams(
          target: QuestionsHarness.target,
          questions: fixtureRound,
          choices: const {
            'q5_1': AnswerChoice.values({'employed'}),
            'q7_2': AnswerChoice.values({'no_search'}),
            'q9_1': AnswerChoice.unknown(),
          },
        ),
      ),
    ).called(1);
  });

  testWidgets('выбор из черновика на месте', (tester) async {
    harness.whenRound(
      choices: const {
        'q5_1': AnswerChoice.unknown(),
        'q7_2': AnswerChoice.values({'no_arrest'}),
        'q9_1': AnswerChoice.unknown(),
      },
    );

    await harness.pump(tester);

    expect(find.text('Выбрать'), findsOneWidget);
    expect(continueButton(tester).isEnabled, isTrue);
  });

  testWidgets('нет сети при отправке — тост, остаёмся', (tester) async {
    harness.whenRound(
      choices: const {
        'q5_1': AnswerChoice.unknown(),
        'q7_2': AnswerChoice.unknown(),
        'q9_1': AnswerChoice.unknown(),
      },
    );
    when(() => harness.mocks.submit(any()))
        .thenAnswer((_) async => const Result.failure(NoConnectionFailure()));
    await harness.pump(tester);

    await tester.tap(find.text('Продолжить'));
    await tester.pump();

    expect(find.text('Нет сети. Проверьте подключение'), findsOneWidget);
    expect(harness.router.turns, isEmpty);
    expect(find.byType(QuestionCard), findsNWidgets(3));
  });

  testWidgets('вопросы не показать — ошибка, «Повторить» грузит заново', (
    tester,
  ) async {
    harness.whenLoad(
      Future.value(const Result.failure(QuestionsUnavailableFailure())),
    );
    await harness.pump(tester);

    expect(find.text('Не удалось показать вопросы'), findsOneWidget);

    harness.whenRound();
    await tester.tap(find.text('Повторить'));
    await tester.pumpAndSettle();

    expect(find.byType(QuestionCard), findsNWidgets(3));
  });

  testWidgets('ошибка — «Вернуться к делу»', (tester) async {
    harness.whenLoad(Future.value(const Result.failure(NoConnectionFailure())));
    await harness.pump(tester);

    await tester.tap(find.text('Вернуться к делу'));
    await tester.pump();

    expect(harness.router.caseCalls, 1);
  });

  testWidgets('«Назад» в шапке и системная «назад» — к делу', (tester) async {
    await harness.pump(tester);

    await tester.tap(find.bySemanticsLabel('Назад'));
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pump();

    expect(harness.router.caseCalls, 2);
  });

  testWidgets('ход больше не ждёт ответов — к делу', (tester) async {
    harness.whenLoad(
      Future.value(
        const Result.success(QuestionRoundGone(TurnStatus.cancelled)),
      ),
    );

    // Экран остаётся на спиннере: уводит роутер, а он здесь фейковый.
    await harness.pump(tester, settle: false);
    await tester.pump();

    expect(harness.router.caseCalls, 1);
  });

  testWidgets('крупный шрифт — без переполнений', (tester) async {
    await harness.pump(tester, textScale: 1.3);

    expect(tester.takeException(), isNull);
  });
}
