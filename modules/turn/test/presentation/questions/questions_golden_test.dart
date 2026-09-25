import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:turn/domain/entities/answer_choice.dart';
import 'package:turn/domain/failures/questions_unavailable_failure.dart';
import 'package:turn/presentation/questions/questions_screen.dart';

import '../../support/questions_harness.dart';

/// Снимки S7 — только светлая тема (D48), корпус макета 402 × 874; раунд
/// длиннее экрана снимается выше — видна вся лента до липкой панели.
void main() {
  late QuestionsHarness harness;

  setUp(() async => harness = await QuestionsHarness.setUp());

  Future<void> expectGolden(String name) => expectLater(
    find.byType(QuestionsScreen),
    matchesGoldenFile('goldens/questions_$name.png'),
  );

  const tall = Size(402, 1400);

  testWidgets('раунд без ответов — «Продолжить» выключена', (tester) async {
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
}
