import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/entities/intake_step.dart';

import '../../support/intake_harness.dart';

/// Снимки шага статуса — только светлая тема, ширина 402 (D48).
void main() {
  late IntakeHarness harness;

  setUp(() async => harness = await IntakeHarness.setUp());
  tearDown(() => harness.dispose());

  Future<void> expectGolden(String name) => expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('goldens/status_$name.png'),
  );

  testWidgets('пустой шаг', (tester) async {
    await harness.pumpStep(tester, IntakeStep.status);

    await expectGolden('empty');
  });

  testWidgets('без выбора после «Дальше» — ошибка', (tester) async {
    await harness.pumpStep(tester, IntakeStep.status);

    await tester.tap(find.text('Дальше'));
    await tester.pumpAndSettle();

    await expectGolden('error');
  });

  testWidgets('«Не возбуждено»: вопрос о листе раскрытием (D84)', (
    tester,
  ) async {
    await harness.pumpStep(tester, IntakeStep.status);

    await tester.tap(find.text('Не возбуждено'));
    await tester.pumpAndSettle();

    await expectGolden('writ_question');
  });

  testWidgets('«Не возбуждено» без ответа после «Дальше» — ошибка (D84)', (
    tester,
  ) async {
    await harness.pumpStep(tester, IntakeStep.status);

    await tester.tap(find.text('Не возбуждено'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Дальше'));
    await tester.pumpAndSettle();

    await expectGolden('writ_error');
  });

  testWidgets('«Да» — шаг 1 из 2 (D84)', (tester) async {
    await harness.pumpStep(tester, IntakeStep.status);

    await tester.tap(find.text('Не возбуждено'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Да, направлял(а)'));
    await tester.pumpAndSettle();

    await expectGolden('writ_sent');
  });
}
