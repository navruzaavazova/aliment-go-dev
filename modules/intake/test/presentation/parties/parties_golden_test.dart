import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/entities/field_value.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/parties_draft.dart';

import '../../support/intake_harness.dart';

/// Снимки S4.1 — только светлая тема, 402 × 874 (D48). 360 × 640, крупный
/// шрифт и удвоенная строка снимками не покрыты — их смотрит тестировщик.
void main() {
  late IntakeHarness harness;

  setUp(() async => harness = await IntakeHarness.setUp());
  tearDown(() => harness.dispose());

  Future<void> expectGolden(String name) => expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('goldens/parties_$name.png'),
  );

  testWidgets('пустой шаг', (tester) async {
    await harness.pumpParties(tester);

    await expectGolden('empty');
  });

  testWidgets('ошибки по «Дальше»', (tester) async {
    await harness.pumpParties(tester);
    await tester.tap(find.text('Дальше'));
    await tester.pumpAndSettle();

    await expectGolden('errors');
  });

  testWidgets('заполнено, у фактического адреса «Не знаю»', (tester) async {
    await harness.pumpParties(
      tester,
      draft: IntakeDraft(
        parties: PartiesDraft(
          creditorFullName: 'Иванова Мария Сергеевна',
          creditorAddress: 'Москва, ул. Тверская, д. 12, кв. 45',
          creditorPhone: '+7 916 000-00-00',
          creditorEmail: 'm.ivanova@mail.ru',
          debtorFullName: 'Иванов Павел Андреевич',
          debtorBirthDate: FieldFilled(DateTime(1988, 4, 2)),
          debtorAddressRegistration: 'Москва, ул. Ленина, д. 1',
          debtorAddressActual: const FieldUnknown(),
        ),
      ),
    );
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -400));
    await tester.pumpAndSettle();

    await expectGolden('unknown');
  });
}
