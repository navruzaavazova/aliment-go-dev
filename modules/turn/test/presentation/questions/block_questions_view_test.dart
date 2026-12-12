import 'dart:convert';

import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:reference/data/dto/question_bank_response.dart';
import 'package:reference/data/mapper/question_bank_mapper.dart';
import 'package:turn/domain/entities/answer_choice.dart';
import 'package:turn/domain/entities/question_round_outcome.dart';
import 'package:turn/domain/entities/questions_target.dart';
import 'package:turn/domain/failures/questions_unavailable_failure.dart';
import 'package:turn/presentation/questions/questions_screen.dart';

import '../../support/block_fixture.dart';
import '../../support/questions_harness.dart';
import '../../support/spec_files.dart';

/// S7 в режиме блока (AG-0037, D74, макет AG-0035 П2).
/// «По месяц» раньше «С месяца» — ошибка Д-144.
const _backwards = AnswerPeriodDraft(from: '12.2025', to: '03.2024');

void main() {
  late QuestionsHarness harness;

  setUp(() async => harness = await QuestionsHarness.setUp());

  const search = BlockQuestionsTarget(caseId: 'case-1', blockId: 'search');
  const tall = Size(402, 1400);

  QuestionRound searchRound({bool hasSkipped = false}) => QuestionRound(
    round: 1,
    questions: fixtureSearchBank.questions,
    blockId: 'search',
    block: fixtureSearchBank.block('search'),
    hasSkipped: hasSkipped,
  );

  testWidgets('шапка «{Блок} · вопросы» без прогресса, без «Не знаю»', (
    tester,
  ) async {
    harness.whenOutcome(searchRound());

    await harness.pump(tester, target: search);

    expect(find.text('Розыск · вопросы'), findsOneWidget);
    expect(find.text('Уточнение 1 из 3'), findsNothing);
    expect(find.text('Не знаю'), findsNothing);
    expect(
      find.textContaining('Пара вопросов, которых не было в анкете'),
      findsNothing,
    );
  });

  testWidgets('часть отвечена в анкете — плашка одной строкой', (tester) async {
    harness.whenOutcome(searchRound(hasSkipped: true));

    await harness.pump(tester, target: search);

    expect(
      find.text('Часть ответов уже есть в анкете — эти вопросы пропускаем.'),
      findsOneWidget,
    );
  });

  testWidgets('show_if: зависимый появляется по «Нет», номера по порядку', (
    tester,
  ) async {
    harness.whenOutcome(searchRound());

    await harness.pump(tester, target: search);
    expect(find.textContaining('Скрывается?'), findsNothing);

    await tester.tap(find.text('Нет'));
    await tester.pumpAndSettle();

    expect(find.text('2 · Скрывается?'), findsOneWidget);
  });

  testWidgets('«Назад» — снять S7 поверх S8', (tester) async {
    harness.whenOutcome(searchRound());

    await harness.pump(tester, target: search);
    await tester.tap(find.bySemanticsLabel('Назад'));
    await tester.pumpAndSettle();

    expect(harness.router.backCalls, 1);
    expect(harness.router.caseCalls, 0);
  });

  testWidgets('всё отвечено — экрана вопросов нет, сразу на S6', (
    tester,
  ) async {
    harness.whenOutcome(const BlockAllAnswered('search'));
    when(() => harness.mocks.submit(any()))
        .thenAnswer((_) async => const Result.success('turn-9'));

    // Пока ход уходит — спиннер загрузки, кадр не успокаивается.
    await harness.pump(tester, target: search, settle: false);
    await tester.pump();

    expect(harness.router.turns, ['turn-9']);
    expect(find.text('Продолжить'), findsNothing);
  });

  testWidgets('ошибка у блока — «Вернуться к плану», снимает S7 (ревью)', (
    tester,
  ) async {
    harness.whenLoad(
      Future.value(const Result.failure(QuestionsUnavailableFailure())),
    );

    await harness.pump(tester, target: search);

    expect(find.text('Вернуться к делу'), findsNothing);
    await tester.tap(find.text('Вернуться к плану'));
    await tester.pumpAndSettle();

    expect(harness.router.backCalls, 1);
  });

  testWidgets('need_info с block_id — шапка блока и обычная плашка раунда', (
    tester,
  ) async {
    harness.whenOutcome(
      QuestionRound(
        round: 1,
        questions: fixtureSearchBank.questions,
        blockId: 'search',
        block: fixtureSearchBank.block('search'),
      ),
    );

    await harness.pump(tester);

    expect(find.text('Розыск · вопросы'), findsOneWidget);
    expect(
      find.textContaining('Пара вопросов, которых не было в анкете'),
      findsOneWidget,
    );
  });

  group('снимки, светлая тема (D48)', () {
    Future<void> expectGolden(String name) => expectLater(
      find.byType(QuestionsScreen),
      matchesGoldenFile('goldens/questions_block_$name.png'),
    );

    testWidgets('Розыск: плашка, зависимый открыт', (tester) async {
      harness.whenOutcome(searchRound(hasSkipped: true));

      await harness.pump(tester, target: search, surfaceSize: tall);
      await tester.tap(find.text('Нет'));
      await tester.pumpAndSettle();

      await expectGolden('search');
    });

    testWidgets('раскрытия: дата, месяц и год, текст под «Другое»', (
      tester,
    ) async {
      harness.whenOutcome(
        QuestionRound(
          round: 1,
          questions: [
            fixtureBlockBank['q15_2']!,
            fixtureBlockBank['q14_2']!,
            fixtureBlockBank['q13_2']!,
          ],
          blockId: 'koap_5_35_1',
          block: fixtureBlockBank.block('koap_5_35_1'),
          choices: {
            'q15_2': const AnswerChoice.values({'yes'}, date: '04.03.2026'),
            'q14_2': const AnswerChoice.values({'yes'}, period: _backwards),
            'q13_2': AnswerChoice.withText({'other'}, 'Не учли платёж'),
          },
        ),
      );

      await harness.pump(
        tester,
        target: const BlockQuestionsTarget(
          caseId: 'case-1',
          blockId: 'koap_5_35_1',
        ),
        surfaceSize: const Size(402, 1700),
      );
      await tester.tap(find.text('Продолжить'));
      await tester.pumpAndSettle();

      await expectGolden('follow_ups');
    });

    testWidgets('отметка «Ареста»: дата оценки позже сегодня (01b, Б3)', (
      tester,
    ) async {
      // Банк v5, который отдаёт Mockoon; «сегодня» в обвязке — 14.10.2026.
      final bank = QuestionBankResponse.fromJson(
        jsonDecode(specFile('question_bank/v5.json').readAsStringSync())
            as Map<String, dynamic>,
      ).toEntity();
      final arrest = bank.questionsOf('arrest_sale');
      harness.whenOutcome(
        QuestionRound(
          round: 1,
          questions: BlockQuestionRules.askSet(arrest, const ['q12_7']),
          blockId: 'arrest_sale',
          block: bank.block('arrest_sale'),
          choices: const {
            'q12_7': AnswerChoice.values({'yes'}, date: '14.09.2026'),
            'q12_8': AnswerChoice.values({'yes'}, date: '12.12.2026'),
            'q12_5': AnswerChoice.values({'yes'}),
            'q12_9': AnswerChoice.values({'no'}),
          },
          onDemand: {
            for (final question in arrest)
              if (question.onDemand) question.id: question,
          },
        ),
      );

      await harness.pump(
        tester,
        target: const BlockQuestionsTarget.ask(
          caseId: 'case-1',
          blockId: 'arrest_sale',
          ask: ['q12_7'],
        ),
        surfaceSize: const Size(402, 1900),
      );
      await tester.tap(find.text('Продолжить'));
      await tester.pumpAndSettle();

      expect(find.text('Дата не может быть позже сегодняшней'), findsOneWidget);
      await expectGolden('ask_date_in_future');
    });
  });
}
