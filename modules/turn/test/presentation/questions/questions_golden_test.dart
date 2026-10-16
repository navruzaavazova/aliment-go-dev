import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:turn/domain/entities/answer_choice.dart';
import 'package:turn/domain/failures/questions_unavailable_failure.dart';
import 'package:turn/presentation/questions/questions_screen.dart';

import '../../support/questions_fixture.dart';
import '../../support/questions_harness.dart';

/// Снимки S7 — только светлая тема (D48), корпус макета 402 × 874; раунд
/// длиннее экрана снимается выше — видна вся лента до липкой панели.
/// «Да» раскрытия (D66).
const _yes = {'yes'};

void main() {
  late QuestionsHarness harness;

  setUp(() async => harness = await QuestionsHarness.setUp());

  Future<void> expectGolden(String name) => expectLater(
    find.byType(QuestionsScreen),
    matchesGoldenFile('goldens/questions_$name.png'),
  );

  const tall = Size(402, 1400);

  testWidgets('раунд без ответов — «Продолжить» активна (D66)', (tester) async {
    await harness.pump(tester, surfaceSize: tall);

    await expectGolden('empty');
  });

  testWidgets('раунд с ответами и «Не знаю»', (tester) async {
    harness.whenRound(
      choices: const {
        'q5_1': AnswerChoice.unknown(),
        'q7_2': AnswerChoice.values({'no_search'}),
        'q9_1': AnswerChoice.unknown(),
      },
    );

    await harness.pump(tester, surfaceSize: tall);

    await expectGolden('answered');
  });

  testWidgets('вопросы не показать', (tester) async {
    harness.whenLoad(
      Future.value(const Result.failure(QuestionsUnavailableFailure())),
    );

    await harness.pump(tester);

    await expectGolden('error');
  });

  testWidgets('группа 2: поля, раскрытие с периодом, «Ничего из этого»', (
    tester,
  ) async {
    harness.whenRound(
      questions: fixtureGroup2Round,
      choices: const {
        'q5_7': AnswerChoice.fields({'name': 'ООО «СтройМонтаж»'}),
        'q5_9': AnswerChoice.values(
          _yes,
          period: AnswerPeriodDraft(from: '2022', to: '2024'),
        ),
        'q5_13': AnswerChoice.values({'none'}),
      },
    );

    await harness.pump(tester, surfaceSize: const Size(402, 1600));

    await expectGolden('group2');
  });

  testWidgets('группа 2: «Да» с периодом «по сегодня» (D67)', (tester) async {
    harness.whenRound(
      questions: fixtureGroup2Round,
      choices: const {
        'q5_9': AnswerChoice.values(
          _yes,
          period: AnswerPeriodDraft(from: '2022', toToday: true),
        ),
      },
    );

    await harness.pump(tester, surfaceSize: const Size(402, 1600));

    await expectGolden('group2_to_today');
  });

  testWidgets('группа 2: ошибки после «Продолжить»', (tester) async {
    // «Да» без периода — не ошибка (D67): период перевёрнут.
    harness.whenRound(
      questions: fixtureGroup2Round,
      choices: const {
        'q5_9': AnswerChoice.values(
          _yes,
          period: AnswerPeriodDraft(from: '2024', to: '2022'),
        ),
      },
    );

    await harness.pump(tester, surfaceSize: const Size(402, 1600));
    await tester.tap(find.text('Продолжить'));
    await tester.pumpAndSettle();

    await expectGolden('group2_errors');
  });
}
