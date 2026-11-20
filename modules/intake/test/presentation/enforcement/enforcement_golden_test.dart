import 'package:alimony_core/alimony_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/entities/enforcement_draft.dart';
import 'package:intake/domain/entities/field_value.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/intake_step.dart';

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
      // Вопросы окончания ниже долга — шагу нужна поверхность выше.
      surfaceSize: const Size(402, 2500),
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
          closedReason: ClosedReason.sentToEmployer,
          writLost: WritLost.bailiffs,
          closingOrderOnHand: YesNoUnknown.yes,
        ),
      ),
    );

    await expectGolden('closed');
  });

  testWidgets(
    'подача листа «нет» · ОСП с начальником · о должнике 412 / 500 (D84)',
    (tester) async {
      await harness.pumpEnforcement(
        tester,
        surfaceSize: tall,
        draft: const IntakeDraft(
          completedSteps: {IntakeStep.status, IntakeStep.parties},
          enforcement: EnforcementDraft(
            status: EnforcementStatus.notOpened,
            writSent: false,
            region: '86',
            ospName:
                'Отделение судебных приставов по г. Нефтеюганску '
                'и Нефтеюганскому району УФССП России по ХМАО — Югре',
            ospAddress: '628305, г. Нефтеюганск, 11Б микрорайон, д. 21',
            ospHeadName: FieldFilled('Абдурахманова-Покровская Е. В.'),
            knownInfo: _knownInfo,
          ),
        ),
      );

      await expectGolden('not_opened');
    },
  );

  testWidgets('подача листа «да» · способ и дата получения (D84)', (
    tester,
  ) async {
    await harness.pumpEnforcement(
      tester,
      draft: IntakeDraft(
        completedSteps: const {IntakeStep.status},
        enforcement: EnforcementDraft(
          status: EnforcementStatus.notOpened,
          writSent: true,
          writChannel: SubmissionChannel.inPerson,
          writReceivedAt: DateTime(2026, 9, 14),
        ),
      ),
    );

    await expectGolden('not_opened_sent');
  });

  testWidgets('подача листа «да» пустая после «Дальше» — ошибки (D84)', (
    tester,
  ) async {
    await harness.pumpEnforcement(
      tester,
      draft: const IntakeDraft(
        completedSteps: {IntakeStep.status},
        enforcement: EnforcementDraft(
          status: EnforcementStatus.notOpened,
          writSent: true,
        ),
      ),
    );

    await tester.tap(find.text('К описанию ситуации'));
    await tester.pumpAndSettle();

    await expectGolden('not_opened_sent_errors');
  });

  testWidgets('«нет» без региона после «Дальше» — ошибка у поля (D67)', (
    tester,
  ) async {
    await harness.pumpEnforcement(
      tester,
      surfaceSize: tall,
      draft: const IntakeDraft(
        enforcement: EnforcementDraft(
          status: EnforcementStatus.notOpened,
          writSent: false,
        ),
      ),
    );

    await tester.tap(find.text('К описанию ситуации'));
    await tester.pumpAndSettle();

    await expectGolden('required');
  });
}

/// Поле о должнике почти до предела — 412 из 500 (кадр `#d13-no`).
const String _knownInfo =
    'Работает вахтой в ООО «Северная буровая компания» с весны '
    '2025, зарплату получает на карту. Есть автомобиль Toyota Camry '
    '2018 г., оформлен на него. Живёт в квартире матери, своей '
    'недвижимости, насколько знаю, нет. Летом уезжает к '
    'родственникам в Тюменскую область, там у них общий гараж и '
    'дачный участок — не знаю, на кого оформлены. Говорил знакомым, '
    'что подрабатывает такси по выходным. Машину держит у матери.';
