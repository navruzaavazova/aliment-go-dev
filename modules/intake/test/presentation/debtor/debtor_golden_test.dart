import 'package:alimony_core/alimony_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/entities/debtor_draft.dart';
import 'package:intake/domain/entities/intake_draft.dart';

import '../../support/intake_harness.dart';

/// Снимки S4.6 — только светлая тема, ширина 402 (D48). Шаг длиннее экрана:
/// снимки сняты на высокой поверхности, чтобы попал весь шаг. Макета нет —
/// вёрстка по ТЗ на компонентах кита, ⏳ дизайнеру на сверку.
void main() {
  late IntakeHarness harness;

  setUp(() async => harness = await IntakeHarness.setUp());
  tearDown(() => harness.dispose());

  Future<void> expectGolden(String name) => expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('goldens/debtor_$name.png'),
  );

  final expanded = IntakeDraft(
    debtor: DebtorDraft(
      wanted: YesNoUnknown.no,
      hidingSigns: HidingSigns.bailiffSaysMissing,
      employment: Employment.officialAndPension,
      hasProperty: HasProperty.both,
      newMarriage: YesNoUnknown.yes,
      spouseProperty: YesNoUnknown.yes,
      spousePropertyKinds: const [
        SpousePropertyKind.car,
        SpousePropertyKind.apartment,
      ],
      drivesCar: YesNoUnknown.unknown,
      administrativeStatus: YesNoUnknown.yes,
      administrativeDate: DateTime(2024, 2, 20),
      worksServed: WorksServed.notAssigned,
      criminalStatus: YesNoUnknown.no,
      documentsOnHand: const [
        DocumentOnHand.openingOrder,
        DocumentOnHand.complaintsAndReplies,
      ],
    ),
  );

  testWidgets('пустой шаг — зависимых вопросов нет', (tester) async {
    await harness.pumpDebtor(tester, surfaceSize: const Size(402, 2100));

    await expectGolden('empty');
  });

  testWidgets('всё раскрыто: розыск, брак, 5.35.1, документы', (tester) async {
    await harness.pumpDebtor(
      tester,
      surfaceSize: const Size(402, 3400),
      draft: expanded,
    );

    await expectGolden('expanded');
  });

  testWidgets('«Ничего нет» и дата в будущем после «Дальше»', (tester) async {
    await harness.pumpDebtor(
      tester,
      surfaceSize: const Size(402, 2700),
      draft: IntakeDraft(
        debtor: DebtorDraft(
          wanted: YesNoUnknown.yes,
          employment: Employment.unknown,
          administrativeStatus: YesNoUnknown.yes,
          administrativeDate: DateTime(2026, 9, 21),
          documentsOnHand: const [],
        ),
      ),
    );

    await tester.tap(find.text('Дальше'));
    await tester.pumpAndSettle();

    await expectGolden('date_in_future');
  });
}
