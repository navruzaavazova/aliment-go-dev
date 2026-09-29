import 'package:alimony_core/alimony_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/entities/enforcement_draft.dart';
import 'package:intake/domain/entities/field_value.dart';
import 'package:intake/domain/entities/intake_draft.dart';

import '../../support/intake_harness.dart';

/// Снимки S4.4 — только светлая тема, 402 × 874 (D48).
void main() {
  late IntakeHarness harness;

  setUp(() async => harness = await IntakeHarness.setUp());
  tearDown(() => harness.dispose());

  EnforcementDraft enforcement(EnforcementStatus status) => EnforcementDraft(
    status: status,
    number: '12345/24/77001-ИП',
    openedAt: DateTime(2024, 6, 3),
    closedAt: DateTime(2025, 2, 11),
    // Название введено, адрес пуст — оба вида поля ОСП на одном снимке.
    ospName: 'ОСП по Центральному АО',
    bailiffName: 'Смирнова А. В.',
    ospHeadName: const FieldUnknown(),
    debtAmount: 320000,
    debtApproximate: false,
    hasCalcOrder: YesNoUnknown.no,
  ).withStatus(status);

  Future<void> expectGolden(String name) => expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('goldens/enforcement_$name.png'),
  );

  for (final (String name, EnforcementStatus status)
      in <(String, EnforcementStatus)>[
        ('opened', EnforcementStatus.active),
        ('not_opened', EnforcementStatus.notOpened),
        ('closed', EnforcementStatus.closed),
      ]) {
    testWidgets('статус — $name', (tester) async {
      await harness.pumpEnforcement(
        tester,
        draft: IntakeDraft(enforcement: enforcement(status)),
      );

      await expectGolden(name);
    });
  }
}
