import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/data/mapper/case_facts_draft_mapper.dart';
import 'package:intake/data/mapper/facts_patch_mapper.dart';
import 'package:intake/domain/entities/child_draft.dart';
import 'package:intake/domain/entities/field_value.dart';
import 'package:intake/domain/entities/intake_step.dart';

void main() {
  const mapper = CaseFactsDraftMapper();

  /// Дело «Окончено», лист потеряли приставы (мок `closed_lost`).
  const json = <String, Object?>{
    'schema_version': 1,
    'creditor': {
      'full_name': 'Иванова Мария Сергеевна',
      'address': 'Москва, ул. Ленина, 1',
      'phone': null,
      'email': 'maria@example.com',
    },
    'debtor': {
      'full_name': 'Иванов Иван Иванович',
      'birth_date': null,
      'address_registration': 'Москва, ул. Мира, 5',
    },
    'children': [
      {'full_name': 'Иванов Пётр Иванович', 'birth_date': '2015-04-01'},
    ],
    'writ': {
      'type': 'court_decision',
      'issued_by': 'Мировой судья участка № 1',
      'issued_at': '2020-02-10',
      'number': 'ВС 012345678',
    },
    'alimony': {'kind': 'share', 'share': '1/4'},
    'enforcement': {
      'status': 'closed',
      'number': '12345/24/77001-ИП',
      'opened_at': '2024-03-01',
      'closed_at': '2026-05-01',
      'region': '77',
      'osp': {'name': 'ОСП по ЦАО', 'address': 'Москва, ул. Садовая, 3'},
      'osp_head_name': 'Петров П. П.',
      'closed_reason': 'impossible',
      'writ_lost': 'bailiffs',
      'closing_order_on_hand': 'no',
    },
    'debt': {
      'amount': 90000,
      'approximate': true,
      'period': {'from': '2024-01-01', 'to': null},
    },
    'debtor_profile': {'wanted': 'no', 'known_info': null},
    'liability': {
      'administrative': {'status': 'yes', 'works_served': 'no'},
    },
  };

  final facts = Facts.fromJson(json);
  const raw = RawFacts(json);

  test('стороны: «не знаю» — по ключу с null, нет ключа — пусто (D44)', () {
    final draft = mapper.toDraft(facts, raw);

    expect(draft.parties.creditorFullName, 'Иванова Мария Сергеевна');
    expect(draft.parties.creditorEmail, 'maria@example.com');
    expect(draft.parties.creditorPhone, isNull);
    expect(draft.parties.debtorBirthDate, const FieldUnknown<DateTime>());
    expect(draft.parties.debtorAddressActual, const FieldEmpty<String>());
    expect(
      mapper.toDraft(facts, RawFacts.empty).parties.debtorBirthDate,
      const FieldEmpty<DateTime>(),
    );
  });

  test('дети, ИД, производство, долг и S4.6 — из фактов', () {
    final draft = mapper.toDraft(facts, raw);

    expect(draft.children, [
      ChildDraft(
        fullName: 'Иванов Пётр Иванович',
        birthDate: DateTime.parse('2015-04-01'),
      ),
    ]);
    expect(draft.writ.number, 'ВС 012345678');
    expect(draft.writ.share, '1/4');
    expect(draft.enforcement.status, EnforcementStatus.closed);
    expect(draft.enforcement.ospHeadName, const FieldFilled('Петров П. П.'));
    expect(draft.enforcement.writLost, WritLost.bailiffs);
    expect(draft.enforcement.debtAmount, 90000);
    expect(draft.enforcement.debtPeriodToToday, isTrue);
    expect(draft.debtor.wanted, YesNoUnknown.no);
    expect(draft.debtor.worksServed, WorksServed.no);
    expect(draft.step, IntakeStep.status);
    expect(draft.completedSteps, isEmpty);
  });

  test('смена на «не возбуждено»: патч правки стирает только поля окончания, стороны, ИД и ОСП не шлёт', () {
    final loaded = mapper.toDraft(facts, raw);
    final draft = loaded.copyWith(
      enforcement: loaded.enforcement
          .withStatus(EnforcementStatus.notOpened)
          .withWritSent(isSent: false),
    );

    final patch = const FactsPatchMapper()
        .caseEdit(draft, baseline: loaded)
        .value;
    final enforcement = patch['enforcement']! as Map<String, Object?>;

    expect(enforcement['status'], 'not_opened');
    expect(enforcement['closed_at'], isNull);
    expect(enforcement['closed_reason'], isNull);
    expect(enforcement['writ_lost'], isNull);
    expect(enforcement['closing_order_on_hand'], isNull);
    // Нетронутое не уходит, скрытое статусом не стирается (D84).
    expect(enforcement.containsKey('osp_head_name'), isFalse);
    expect(enforcement.containsKey('number'), isFalse);
    expect(enforcement.containsKey('opened_at'), isFalse);
    expect(patch.containsKey('creditor'), isFalse);
    expect(patch.containsKey('writ'), isFalse);
    expect(patch.containsKey('debt'), isFalse);
    expect(patch.containsKey('children'), isFalse);
    expect(patch.containsKey('debtor_profile'), isFalse);
    expect(patch.containsKey('liability'), isFalse);
  });

  test('рубли с копейками: черновик показывает целые, патч правки сумм не перезаписывает', () {
    final json2 = <String, Object?>{
      ...json,
      'alimony': {'kind': 'fixed', 'fixed_amount': 5000.75},
      'debt': {'amount': 90000.5},
    };
    final loaded = mapper.toDraft(Facts.fromJson(json2), RawFacts(json2));
    expect(loaded.writ.fixedAmount, 5001);
    expect(loaded.enforcement.debtAmount, 90001);

    for (final status in [
      EnforcementStatus.notOpened,
      EnforcementStatus.active,
      EnforcementStatus.closed,
    ]) {
      final draft = loaded.withStatusChanged(status);
      final patch = const FactsPatchMapper()
          .caseEdit(draft, baseline: loaded)
          .value;

      expect(patch.containsKey('alimony'), isFalse, reason: '$status');
      expect(patch.containsKey('debt'), isFalse, reason: '$status');
    }
  });
}
