import 'package:alimony_core/alimony_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/entities/enforcement_draft.dart';
import 'package:intake/domain/entities/field_value.dart';
import 'package:intake/domain/entities/intake_draft.dart';

import '../../support/intake_harness.dart';

/// Снимки S4.4 — только светлая тема, ширина 402 (D48). Шаг длиннее экрана:
/// снимки состояний сняты на высокой поверхности, чтобы попал весь шаг.
void main() {
  late IntakeHarness harness;

  setUp(() async => harness = await IntakeHarness.setUp());
  tearDown(() => harness.dispose());

  const tall = Size(402, 1900);

  Future<void> expectGolden(String name) => expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('goldens/enforcement_$name.png'),
  );

  testWidgets(
    'возбуждено · регион · ФССП · «по сегодня» · дата постановления',
    (tester) async {
      await harness.pumpEnforcement(
        tester,
        surfaceSize: tall,
        draft: IntakeDraft(
          enforcement: EnforcementDraft(
            status: EnforcementStatus.active,
            number: '12345/24/77001-ИП',
            openedAt: DateTime(2024, 6, 3),
            bailiffName: 'Смирнова А. В.',
            ospHeadName: const FieldUnknown(),
            inFsspDatabase: YesNoUnknown.yes,
            region: '77',
            // Название введено, адрес пуст — оба вида поля ОСП на одном снимке.
            ospName: 'ОСП по Центральному АО',
            debtAmount: 320000,
            debtApproximate: false,
            debtPeriodFrom: DateTime(2024, 6),
            debtPeriodToToday: true,
            hasCalcOrder: YesNoUnknown.yes,
            calcDate: DateTime(2025, 8, 15),
          ),
        ),
      );

      await expectGolden('opened');
    },
  );

  testWidgets('окончено · примерная · «с — по» · «запрашивали»', (
    tester,
  ) async {
    await harness.pumpEnforcement(
      tester,
      surfaceSize: tall,
      draft: IntakeDraft(
        enforcement: EnforcementDraft(
          status: EnforcementStatus.closed,
          number: '12345/24/77001-ИП',
          openedAt: DateTime(2024, 6, 3),
          closedAt: DateTime(2025, 2, 11),
          bailiffName: 'Смирнова А. В.',
          ospHeadName: const FieldFilled('Кузнецов П. Р.'),
          inFsspDatabase: YesNoUnknown.no,
          region: '50',
          ospName: 'Химкинский РОСП',
          ospAddress: 'Химки, ул. Ленинградская, 2',
          debtAmount: 300000,
          debtApproximate: true,
          debtPeriodFrom: DateTime(2023),
          debtPeriodTo: DateTime(2026, 4, 30),
          hasCalcOrder: YesNoUnknown.no,
          calcRequested: YesNoUnknown.no,
        ),
      ),
    );

    await expectGolden('closed');
  });

  testWidgets(
    'не возбуждено · регион не выбран — плашка без кнопки · «не знаю»',
    (tester) async {
      await harness.pumpEnforcement(
        tester,
        surfaceSize: tall,
        draft: const IntakeDraft(
          enforcement: EnforcementDraft(
            status: EnforcementStatus.notOpened,
            debtAmount: 50000,
            debtApproximate: true,
            hasCalcOrder: YesNoUnknown.unknown,
          ),
        ),
      );

      await expectGolden('not_opened');
    },
  );

  testWidgets('без региона и суммы после «Дальше» — ошибки у полей (D67)', (
    tester,
  ) async {
    await harness.pumpEnforcement(
      tester,
      surfaceSize: tall,
      draft: const IntakeDraft(
        enforcement: EnforcementDraft(status: EnforcementStatus.notOpened),
      ),
    );

    await tester.tap(find.text('Дальше'));
    await tester.pumpAndSettle();

    await expectGolden('required');
  });
}
