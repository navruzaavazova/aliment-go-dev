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
      inFsspDatabase: YesNoUnknown.yes,
      region: '77',
      ospName: 'ОСП по ЦАО',
      ospAddress: 'Москва, ул. Садовая, 3',
      bailiffName: 'Сидоров С. С.',
      ospHeadName: const FieldFilled('Петров П. П.'),
      debtAmount: 450000,
      debtApproximate: true,
      debtPeriodFrom: DateTime.parse('2023-01-01'),
      debtPeriodToToday: true,
      hasCalcOrder: YesNoUnknown.no,
      calcRequested: YesNoUnknown.yes,
      closedReason: ClosedReason.impossible,
      writLost: WritLost.no,
      closingOrderOnHand: YesNoUnknown.yes,
    );

    test('«не возбуждено» + лист направлен — ОСП, начальник и known_info стираются, способ и дата остаются (D84)', () {
      final enforcement = filled
          .withStatus(EnforcementStatus.notOpened)
          .withWritSent(isSent: true);
      final notSent = const EnforcementDraft(
        status: EnforcementStatus.notOpened,
        region: '86',
        knownInfo: 'Работает вахтой',
      ).withWritSent(isSent: false);

      expect(enforcement.region, isNull);
      expect(enforcement.ospName, isNull);
      expect(enforcement.ospAddress, isNull);
      expect(enforcement.ospHeadName, const FieldEmpty<String>());
      expect(enforcement.knownInfo, isNull);
      expect(notSent.region, '86');
      expect(notSent.knownInfo, 'Работает вахтой');
      expect(notSent.withStatus(EnforcementStatus.active).knownInfo, isNull);
    });

    test('не возбуждено — ОСП и долг без постановления о расчёте (D73)', () {
      final enforcement = filled.withStatus(EnforcementStatus.notOpened);

      expect(enforcement.number, isNull);
      expect(enforcement.openedAt, isNull);
      expect(enforcement.closedAt, isNull);
      expect(enforcement.bailiffName, isNull);
      // Начальник ОСП — в «Подаче листа» при «нет» (D84).
      expect(enforcement.ospHeadName, filled.ospHeadName);
      expect(enforcement.ospName, 'ОСП по ЦАО');
      expect(enforcement.ospAddress, 'Москва, ул. Садовая, 3');
      expect(enforcement.debtAmount, 450000);
      expect(enforcement.debtApproximate, isTrue);
      expect(enforcement.hasCalcOrder, isNull);
      expect(enforcement.closedReason, isNull);
      expect(enforcement.writLost, isNull);
      expect(enforcement.closingOrderOnHand, isNull);
      expect(enforcement.inFsspDatabase, isNull);
      expect(enforcement.region, '77');
      expect(
        enforcement.debtPeriod,
        Period(from: DateTime.parse('2023-01-01')),
      );
      expect(enforcement.calcRequested, isNull);
    });

    test('возбуждено — всё, кроме даты и вопросов окончания', () {
      final enforcement = filled.withStatus(EnforcementStatus.active);

      expect(enforcement.closedAt, isNull);
      expect(enforcement.closedReason, isNull);
      expect(enforcement.writLost, isNull);
      expect(enforcement.closingOrderOnHand, isNull);
      expect(enforcement.calcRequested, YesNoUnknown.yes);
      expect(enforcement.number, '12345/24/77001-ИП');
      expect(enforcement.bailiffName, 'Сидоров С. С.');
      expect(enforcement.ospHeadName, const FieldFilled('Петров П. П.'));
      expect(enforcement.inFsspDatabase, YesNoUnknown.yes);
    });

    test('окончено — ничего не стирается', () {
      expect(filled.withStatus(EnforcementStatus.closed), filled);
    });

    test('«Подача листа» — только при «не возбуждено» (D73)', () {
      final sent = EnforcementDraft(
        status: EnforcementStatus.notOpened,
        writSent: true,
        writChannel: SubmissionChannel.inPerson,
        writReceivedAt: DateTime.parse('2026-10-20'),
      );

      expect(sent.withStatus(EnforcementStatus.notOpened), sent);
      for (final status in [
        EnforcementStatus.active,
        EnforcementStatus.closed,
      ]) {
        final enforcement = sent.withStatus(status);

        expect(enforcement.writSent, isNull);
        expect(enforcement.writChannel, isNull);
        expect(enforcement.writReceivedAt, isNull);
      }
    });

    test('лист не направляли — способ и дата стираются', () {
      final sent = EnforcementDraft(
        status: EnforcementStatus.notOpened,
        writSent: true,
        writChannel: SubmissionChannel.post,
        writReceivedAt: DateTime.parse('2026-10-20'),
      );

      for (final isSent in [false, null]) {
        final enforcement = sent.withWritSent(isSent: isSent);

        expect(enforcement.writSent, isSent);
        expect(enforcement.writChannel, isNull);
        expect(enforcement.writReceivedAt, isNull);
      }
    });

    test('статус из данных «unknown» поля не трогает', () {
      final enforcement = filled.withStatus(EnforcementStatus.unknown);

      expect(enforcement.status, EnforcementStatus.unknown);
      expect(enforcement.closedAt, DateTime.parse('2025-03-01'));
      expect(enforcement.number, '12345/24/77001-ИП');
    });
  });

  group('EnforcementDraft.withCalcOrder — ветка постановления (D47)', () {
    final draft = EnforcementDraft(
      hasCalcOrder: YesNoUnknown.yes,
      calcDate: DateTime.parse('2024-07-15'),
      calcRequested: YesNoUnknown.no,
    );

    test('«да» — остаётся дата, «запрашивали» стирается', () {
      final enforcement = draft.withCalcOrder(YesNoUnknown.yes);

      expect(enforcement.calcDate, DateTime.parse('2024-07-15'));
      expect(enforcement.calcRequested, isNull);
    });

    test('«нет» и «не знаю» — остаётся «запрашивали», дата стирается', () {
      for (final answer in [YesNoUnknown.no, YesNoUnknown.unknown]) {
        final enforcement = draft.withCalcOrder(answer);

        expect(enforcement.calcDate, isNull);
        expect(enforcement.calcRequested, YesNoUnknown.no);
      }
    });

    test('без ответа — стираются обе ветки', () {
      final enforcement = draft.withCalcOrder(null);

      expect(enforcement.calcDate, isNull);
      expect(enforcement.calcRequested, isNull);
    });
  });

  group('EnforcementDraft.debtPeriod', () {
    test('без «с» периода нет', () {
      expect(
        EnforcementDraft(debtPeriodTo: DateTime.parse('2024-01-01')).debtPeriod,
        isNull,
      );
    });

    test('«по сегодня» — to: null, даже если «по» было введено', () {
      final draft = EnforcementDraft(
        debtPeriodFrom: DateTime.parse('2023-01-01'),
        debtPeriodTo: DateTime.parse('2024-01-01'),
        debtPeriodToToday: true,
      );

      expect(draft.debtPeriod, Period(from: DateTime.parse('2023-01-01')));
    });

    test('«с — по»', () {
      final draft = EnforcementDraft(
        debtPeriodFrom: DateTime.parse('2023-01-01'),
        debtPeriodTo: DateTime.parse('2024-01-01'),
      );

      expect(draft.debtPeriod?.to, DateTime.parse('2024-01-01'));
    });
  });

  group('EnforcementDraft JSON', () {
    test('старый черновик без полей AG-0024 читается, новые пустые', () {
      final draft = EnforcementDraft.fromJson(const {
        'status': 'active',
        'debt_amount': 1000,
        'has_calc_order': 'yes',
      });

      expect(draft.region, isNull);
      expect(draft.inFsspDatabase, isNull);
      expect(draft.debtPeriodToToday, isFalse);
      expect(draft.calcDate, isNull);
      expect(draft.calcRequested, isNull);
    });

    test('round trip с новыми полями', () {
      final draft = EnforcementDraft(
        inFsspDatabase: YesNoUnknown.no,
        region: '50',
        debtPeriodFrom: DateTime.parse('2023-01-01'),
        debtPeriodToToday: true,
        hasCalcOrder: YesNoUnknown.yes,
        calcDate: DateTime.parse('2024-07-15'),
      );

      expect(EnforcementDraft.fromJson(draft.toJson()), draft);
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
