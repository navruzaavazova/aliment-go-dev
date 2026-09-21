import 'package:alimony_core/alimony_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/entities/child_draft.dart';
import 'package:intake/domain/entities/enforcement_draft.dart';
import 'package:intake/domain/entities/field_value.dart';
import 'package:intake/domain/entities/writ_draft.dart';

void main() {
  group('WritDraft.withKind — скрытые поля стираются в черновике (D47)', () {
    final filled = WritDraft(
      type: WritType.courtOrder,
      issuedBy: 'Судебный участок № 5',
      issuedAt: DateTime.parse('2020-02-10'),
      number: '2-123/2020',
      alimonyKind: AlimonyKind.mixed,
      share: '1/4',
      fixedAmount: 12500,
      fixedSince: DateTime.parse('2024-01-01'),
    );

    test('в долях — остаётся доля, сумма и дата стираются', () {
      final writ = filled.withKind(AlimonyKind.share);

      expect(writ.alimonyKind, AlimonyKind.share);
      expect(writ.share, '1/4');
      expect(writ.fixedAmount, isNull);
      expect(writ.fixedSince, isNull);
    });

    test('в твёрдой сумме — остаются сумма и дата, доля стирается', () {
      final writ = filled.withKind(AlimonyKind.fixed);

      expect(writ.share, isNull);
      expect(writ.fixedAmount, 12500);
      expect(writ.fixedSince, DateTime.parse('2024-01-01'));
    });

    test('смешанно — доля и сумма, дата не спрашивается (⏳ Q29)', () {
      final writ = filled.withKind(AlimonyKind.mixed);

      expect(writ.share, '1/4');
      expect(writ.fixedAmount, 12500);
      expect(writ.fixedSince, isNull);
    });

    test('реквизиты документа от вида назначения не зависят', () {
      final writ = filled.withKind(AlimonyKind.fixed);

      expect(writ.type, WritType.courtOrder);
      expect(writ.issuedBy, 'Судебный участок № 5');
      expect(writ.issuedAt, DateTime.parse('2020-02-10'));
      expect(writ.number, '2-123/2020');
    });
  });

  group('EnforcementDraft.withStatus — скрытые поля стираются (D47)', () {
    final filled = EnforcementDraft(
      status: EnforcementStatus.closed,
      number: '12345/24/77001-ИП',
      openedAt: DateTime.parse('2024-03-01'),
      closedAt: DateTime.parse('2025-03-01'),
      ospName: 'ОСП по ЦАО',
      ospAddress: 'Москва, ул. Садовая, 3',
      bailiffName: 'Сидоров С. С.',
      ospHeadName: const FieldFilled('Петров П. П.'),
      debtAmount: 450000,
      debtApproximate: true,
      hasCalcOrder: YesNoUnknown.no,
    );

    test('не возбуждено — остаются только ОСП и долг', () {
      final enforcement = filled.withStatus(EnforcementStatus.notOpened);

      expect(enforcement.number, isNull);
      expect(enforcement.openedAt, isNull);
      expect(enforcement.closedAt, isNull);
      expect(enforcement.bailiffName, isNull);
      expect(enforcement.ospHeadName, const FieldEmpty<String>());
      expect(enforcement.ospName, 'ОСП по ЦАО');
      expect(enforcement.ospAddress, 'Москва, ул. Садовая, 3');
      expect(enforcement.debtAmount, 450000);
      expect(enforcement.debtApproximate, isTrue);
      expect(enforcement.hasCalcOrder, YesNoUnknown.no);
    });

    test('возбуждено — всё, кроме даты окончания', () {
      final enforcement = filled.withStatus(EnforcementStatus.active);

      expect(enforcement.closedAt, isNull);
      expect(enforcement.number, '12345/24/77001-ИП');
      expect(enforcement.bailiffName, 'Сидоров С. С.');
      expect(enforcement.ospHeadName, const FieldFilled('Петров П. П.'));
    });

    test('окончено — ничего не стирается', () {
      expect(filled.withStatus(EnforcementStatus.closed), filled);
    });

    test('статус из данных «unknown» поля не трогает', () {
      final enforcement = filled.withStatus(EnforcementStatus.unknown);

      expect(enforcement.status, EnforcementStatus.unknown);
      expect(enforcement.closedAt, DateTime.parse('2025-03-01'));
      expect(enforcement.number, '12345/24/77001-ИП');
    });
  });

  group('ChildDraft — пустая строка не имя', () {
    test('пробельное ФИО — карточка не дозаполнена', () {
      final child = ChildDraft(
        fullName: '   ',
        birthDate: DateTime.parse('2018-05-01'),
      );

      expect(child.isComplete, isFalse);
      expect(child.toChild(), isNull);
    });

    test('ФИО уходит без пробелов по краям', () {
      final child = ChildDraft(
        fullName: '  Иванов Пётр ',
        birthDate: DateTime.parse('2018-05-01'),
      );

      expect(child.toChild()?.fullName, 'Иванов Пётр');
    });
  });
}
