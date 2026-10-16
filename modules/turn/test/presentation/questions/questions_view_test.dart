import 'dart:async';

import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:turn/domain/entities/answer_choice.dart';
import 'package:turn/domain/entities/question_round_outcome.dart';
import 'package:turn/domain/failures/questions_unavailable_failure.dart';
import 'package:turn/domain/usecases/submit_answers_use_case.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../support/questions_fixture.dart';
import '../../support/questions_harness.dart';

const _yes = {'yes'};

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

  testWidgets('«Продолжить» всегда: сначала ошибки, затем ответы уходят', (
    tester,
  ) async {
    when(() => harness.mocks.submit(any()))
        .thenAnswer((_) async => const Result.success('turn-2'));
    await harness.pump(tester);

    expect(continueButton(tester).isEnabled, isTrue);
    expect(find.text('Выберите ответ'), findsNothing);

    await tester.tap(find.text('Продолжить'));
    await tester.pumpAndSettle();

    expect(find.text('Выберите ответ'), findsNWidgets(3));
    verifyNever(() => harness.mocks.submit(any()));

    await tester.ensureVisible(find.text('Да, официально'));
    await tester.tap(find.text('Да, официально'));
    await tester.pump();
    expect(find.text('Выберите ответ'), findsNWidgets(2));

    await tester.ensureVisible(find.text('Не объявлял розыск'));
    await tester.tap(find.text('Не объявлял розыск'));
    await tester.pump();
    await tester.ensureVisible(find.text('Не знаю').last);
    await tester.tap(find.text('Не знаю').last);
    await tester.pump();
    expect(find.text('Выберите ответ'), findsNothing);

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

  group('группа 2 (D66)', () {
    testWidgets('три вида: поля, раскрытие без ссылки, «Ничего из этого»', (
      tester,
    ) async {
      harness.whenRound(questions: fixtureGroup2Round);
      await harness.pump(tester);

      final cards = tester
          .widgetList<QuestionCard>(find.byType(QuestionCard))
          .toList();
      expect(cards.map((card) => card.kind), [
        QuestionCardKind.fields,
        QuestionCardKind.single,
        QuestionCardKind.multi,
      ]);
      expect(cards.map((card) => card.unknown), [
        QuestionCardUnknown.toggle,
        QuestionCardUnknown.none,
        QuestionCardUnknown.toggle,
      ]);
      expect(cards.first.fields.map((field) => field.label), [
        'Название',
        'Адрес · необязательно',
      ]);
      expect(cards[1].options.map((option) => option.label), [
        'Да',
        'Нет',
        'Не знаю',
      ]);
      expect(cards[2].options.last.isExclusive, isTrue);
    });

    testWidgets('«Да» раскрывает период, ввод уходит в блок', (tester) async {
      harness.whenRound(questions: fixtureGroup2Round);
      await harness.pump(tester);

      await tester.ensureVisible(find.text('Да'));
      await tester.tap(find.text('Да'));
      await tester.pumpAndSettle();
      expect(find.byType(QuestionYearPeriodField), findsOneWidget);

      await tester.enterText(
        find
            .descendant(
              of: find.byType(QuestionYearPeriodField),
              matching: find.byType(TextField),
            )
            .first,
        '2022',
      );
      await tester.pump();

      final card = tester
          .widgetList<QuestionCard>(find.byType(QuestionCard))
          .elementAt(1);
      final field = card.followUp! as QuestionYearPeriodField;
      expect(field.from, '2022');

      await tester.tap(find.text('Нет'));
      await tester.pumpAndSettle();
      expect(find.byType(QuestionYearPeriodField), findsNothing);
    });

    testWidgets('ошибки после «Продолжить» и прокрутка к первой', (
      tester,
    ) async {
      harness.whenRound(
        questions: fixtureGroup2Round,
        choices: const {
          'q5_7': AnswerChoice.fields({'name': 'ООО'}),
          'q5_9': AnswerChoice.values(
            _yes,
            period: AnswerPeriodDraft(from: '2024', to: '2022'),
          ),
        },
      );
      await harness.pump(tester);

      await tester.tap(find.text('Продолжить'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Годы — четыре цифры'), findsOneWidget);
      expect(
        find.text('Отметьте вариант или «Ничего из этого»'),
        findsOneWidget,
      );
      expect(find.text('Заполните поле или нажмите «Не знаю»'), findsNothing);
      verifyNever(() => harness.mocks.submit(any()));
    });

    testWidgets('прокрутка к первой карточке с ошибкой', (tester) async {
      harness.whenRound(
        questions: fixtureGroup2Round,
        choices: const {
          'q5_7': AnswerChoice.fields({'name': 'ООО'}),
          'q5_9': AnswerChoice.values({'no'}),
        },
      );
      await harness.pump(tester);
      final scrollable = find.byType(Scrollable).first;
      double offset() =>
          tester.state<ScrollableState>(scrollable).position.pixels;
      expect(offset(), 0);

      await tester.tap(find.text('Продолжить'));
      await tester.pumpAndSettle();

      expect(offset(), greaterThan(0));
      expect(
        find.text('Отметьте вариант или «Ничего из этого»'),
        findsOneWidget,
      );
    });

    testWidgets('пока ответы уходят, поля работодателя не правятся', (
      tester,
    ) async {
      harness.whenRound(
        questions: fixtureGroup2Round,
        choices: const {
          'q5_7': AnswerChoice.fields({'name': 'ООО'}),
          'q5_9': AnswerChoice.values({'no'}),
          'q5_13': AnswerChoice.values({'none'}),
        },
      );
      final sending = Completer<Result<AppFailure, String>>();
      when(() => harness.mocks.submit(any())).thenAnswer((_) => sending.future);
      await harness.pump(tester);

      await tester.tap(find.text('Продолжить'));
      await tester.pump();

      final inputs = tester.widgetList<AppTextField>(find.byType(AppTextField));
      expect(inputs.every((field) => field.readOnly), isTrue);

      sending.complete(const Result.failure(NoConnectionFailure()));
      await tester.pump();
      expect(
        tester
            .widgetList<AppTextField>(find.byType(AppTextField))
            .every((field) => !field.readOnly),
        isTrue,
      );
    });
  });
}
