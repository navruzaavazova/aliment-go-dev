import 'package:alimony_core/alimony_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/presentation/enforcement/enforcement_form.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../support/intake_harness.dart';

void main() {
  late IntakeHarness harness;

  setUp(() async => harness = await IntakeHarness.setUp());
  tearDown(() => harness.dispose());

  Future<void> selectStatus(WidgetTester tester, String label) async {
    await tester.tap(find.text(label).first);
    await tester.pumpAndSettle();
  }

  testWidgets('первый вход: шаг 4 из 5, «Возбуждено», поля производства', (
    tester,
  ) async {
    await harness.pumpEnforcement(tester);

    expect(find.text('Анкета · шаг 4 из 5'), findsOneWidget);
    expect(
      tester
          .widget<SegmentedTabs>(find.byType(SegmentedTabs).first)
          .selectedIndex,
      0,
    );
    expect(find.text('Номер ИП'), findsOneWidget);
    expect(find.text('Пристав'), findsOneWidget);
    expect(find.text('Начальник ОСП'), findsOneWidget);
    expect(find.text('Выберите отдел'), findsOneWidget);
  });

  testWidgets('«Не возбуждено» оставляет ОСП и долг', (tester) async {
    await harness.pumpEnforcement(tester);

    await selectStatus(tester, 'Не возбуждено');

    expect(find.text('Номер ИП'), findsNothing);
    expect(find.text('Пристав'), findsNothing);
    expect(find.text('Начальник ОСП'), findsNothing);
    expect(find.byType(PickerField), findsOneWidget);
    expect(find.text('Сумма, ₽'), findsOneWidget);
  });

  testWidgets('«Окончено» добавляет дату окончания', (tester) async {
    await harness.pumpEnforcement(tester);

    await selectStatus(tester, 'Окончено');

    expect(find.byType(DateField), findsNWidgets(2));
  });

  testWidgets('ОСП — заглушка: нажатие ничего не открывает', (tester) async {
    await harness.pumpEnforcement(tester);

    await tester.tap(find.byType(PickerField));
    await tester.pumpAndSettle();

    expect(find.text('Выберите отдел'), findsOneWidget);
    expect(harness.router.nextCalls, 0);
  });

  testWidgets('«Не знаю» у начальника ОСП и тач-зона ссылки', (tester) async {
    await harness.pumpEnforcement(tester);
    await tester.ensureVisible(find.byType(UnknownAnswerField));

    final link = tester.getSize(find.byType(TextLink));
    expect(link.height, greaterThanOrEqualTo(AlgShapes.minTouch));
    expect(link.width, greaterThanOrEqualTo(AlgShapes.minTouch));

    await tester.tap(find.byType(TextLink));
    await tester.pump();

    expect(find.text('Ввести'), findsOneWidget);
    expect(
      harness.session.formOf<EnforcementForm>()?.isOspHeadNameUnknown,
      isTrue,
    );
  });

  testWidgets('сумма с копейками по «Дальше» — текст SPEC §5', (tester) async {
    await harness.pumpEnforcement(tester);
    final amount = find.descendant(
      of: find.byType(AmountField),
      matching: find.byType(EditableText),
    );
    await tester.ensureVisible(amount);
    await tester.enterText(amount, '320 000,50');

    await tester.tap(find.text('Дальше'));
    await tester.pumpAndSettle();

    expect(find.text('Только цифры, без копеек'), findsOneWidget);
  });

  testWidgets('чипы постановления и тач-зона 48', (tester) async {
    await harness.pumpEnforcement(tester);
    await tester.ensureVisible(find.text('Да'));

    for (final chip in <String>['Да', 'Нет', 'Не знаю']) {
      expect(
        tester
            .getSize(
              find.ancestor(
                of: find.text(chip),
                matching: find.byType(FilterPill),
              ),
            )
            .height,
        greaterThanOrEqualTo(AlgShapes.minTouch),
      );
    }

    await tester.tap(find.text('Нет'));
    await tester.pump();

    expect(
      harness.session.formOf<EnforcementForm>()?.hasCalcOrder,
      YesNoUnknown.no,
    );
  });

  testWidgets('пустой шаг проходит «Дальше»', (tester) async {
    await harness.pumpEnforcement(tester);

    await tester.tap(find.text('Дальше'));
    await tester.pumpAndSettle();

    expect(harness.router.nextCalls, 1);
  });
}
