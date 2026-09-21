import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../support/intake_harness.dart';

void main() {
  late IntakeHarness harness;

  setUp(() async => harness = await IntakeHarness.setUp());
  tearDown(() => harness.dispose());

  testWidgets('пусто: шаг 5 из 5, прогресс 1, тексты макета', (tester) async {
    await harness.pumpSubmissions(tester);

    expect(find.text('Что уже подавалось'), findsOneWidget);
    expect(find.text('Анкета · шаг 5 из 5'), findsOneWidget);
    expect(tester.widget<StepProgress>(find.byType(StepProgress)).value, 1);
    expect(find.text('Ничего не подавали?'), findsOneWidget);
    expect(find.text('Добавить подачу'), findsOneWidget);
    expect(find.text('Ничего не подавали — к ситуации'), findsOneWidget);
  });

  testWidgets('«Добавить подачу» пока ничего не открывает', (tester) async {
    await harness.pumpSubmissions(tester);

    await tester.tap(find.text('Добавить подачу'));
    await tester.pumpAndSettle();

    expect(harness.router.nextCalls, 0);
    expect(find.text('Ничего не подавали?'), findsOneWidget);
  });

  testWidgets('липкая кнопка — сохранение и переход к ситуации', (
    tester,
  ) async {
    await harness.pumpSubmissions(tester);

    await tester.tap(find.text('Ничего не подавали — к ситуации'));
    await tester.pumpAndSettle();

    expect(harness.router.nextCalls, 1);
  });
}
