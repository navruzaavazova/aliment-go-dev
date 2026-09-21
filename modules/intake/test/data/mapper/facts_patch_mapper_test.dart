import 'package:alimony_core/alimony_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/data/mapper/facts_patch_mapper.dart';
import 'package:intake/domain/entities/child_draft.dart';
import 'package:intake/domain/entities/enforcement_draft.dart';
import 'package:intake/domain/entities/field_value.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/entities/parties_draft.dart';
import 'package:intake/domain/entities/writ_draft.dart';

void main() {
  const mapper = FactsPatchMapper();

  Map<String, Object?> branch(Map<String, Object?> patch, String key) =>
      patch[key]! as Map<String, Object?>;

  group('Три состояния поля в одном патче', () {
    final draft = IntakeDraft(
      parties: PartiesDraft(
        creditorFullName: 'Иванова Анна Петровна',
        debtorFullName: 'Иванов Иван Иванович',
        // Заполнено.
        debtorBirthDate: FieldFilled(DateTime.parse('1988-03-12')),
        // «Не знаю» — уходит null.
        debtorAddressActual: const FieldUnknown(),
        // Адрес регистрации не заполняли — ключа быть не должно.
      ),
    );

    test(
      'заполнено — значение, «не знаю» — null, не заполнено — ключа нет',
      () {
        final debtor = branch(mapper.snapshot(draft).value, 'debtor');

        expect(debtor['full_name'], 'Иванов Иван Иванович');
        expect(debtor['birth_date'], '1988-03-12');
        expect(debtor.containsKey('address_actual'), isTrue);
        expect(debtor['address_actual'], isNull);
        expect(debtor.containsKey('address_registration'), isFalse);
      },
    );

    test('незаполненная ветка в патч не попадает', () {
      final patch = mapper.snapshot(draft).value;

      expect(patch.containsKey('writ'), isFalse);
      expect(patch.containsKey('alimony'), isFalse);
      expect(patch.containsKey('enforcement'), isFalse);
      expect(patch.containsKey('debt'), isFalse);
    });

    test('снимок несёт версию схемы — по нему создаётся дело', () {
      expect(mapper.snapshot(draft).value['schema_version'], 1);
    });
  });

  group('Дети', () {
    test('уходят массивом целиком — merge-patch заменяет массив', () {
      final draft = IntakeDraft(
        children: [
          ChildDraft(
            fullName: 'Иванов Пётр',
            birthDate: DateTime.parse('2018-05-01'),
          ),
          ChildDraft(
            fullName: 'Иванова Мария',
            birthDate: DateTime.parse('2012-12-31'),
          ),
        ],
      );

      expect(mapper.snapshot(draft).value['children'], [
        {'full_name': 'Иванов Пётр', 'birth_date': '2018-05-01'},
        {'full_name': 'Иванова Мария', 'birth_date': '2012-12-31'},
      ]);
    });

    test('недозаполненные карточки не уезжают на сервер', () {
      final draft = IntakeDraft(
        children: [
          ChildDraft(
            fullName: 'Иванов Пётр',
            birthDate: DateTime.parse('2018-05-01'),
          ),
          const ChildDraft(fullName: 'Без даты'),
        ],
      );

      expect((mapper.snapshot(draft).value['children']! as List).length, 1);
    });

    test('пустой список — это «не дошёл до шага», а не «детей нет»', () {
      expect(
        mapper.snapshot(const IntakeDraft()).value.containsKey('children'),
        isFalse,
      );
    });
  });

  group('Исполнительный документ и алименты', () {
    test('enum уходит значением контракта, суммы и даты — как в схеме', () {
      final draft = IntakeDraft(
        writ: WritDraft(
          type: WritType.courtOrder,
          issuedBy: 'Судебный участок № 5',
          issuedAt: DateTime.parse('2020-02-10'),
          number: '2-123/2020',
          alimonyKind: AlimonyKind.fixed,
          fixedAmount: 12500,
          fixedSince: DateTime.parse('2024-01-01'),
        ),
      );

      final patch = mapper.snapshot(draft).value;

      expect(branch(patch, 'writ'), {
        'type': 'court_order',
        'issued_by': 'Судебный участок № 5',
        'issued_at': '2020-02-10',
        'number': '2-123/2020',
      });
      expect(branch(patch, 'alimony'), {
        'kind': 'fixed',
        'fixed_amount': 12500,
        'fixed_since': '2024-01-01',
      });
    });

    test('доля — строкой: суд назначает любую', () {
      const draft = IntakeDraft(
        writ: WritDraft(alimonyKind: AlimonyKind.share, share: '1/6'),
      );

      expect(branch(mapper.snapshot(draft).value, 'alimony'), {
        'kind': 'share',
        'share': '1/6',
      });
    });

    test('mixed_variant анкета не заполняет — ⏳ Q29', () {
      const draft = IntakeDraft(
        writ: WritDraft(alimonyKind: AlimonyKind.mixed, share: '1/4'),
      );

      expect(
        branch(
          mapper.snapshot(draft).value,
          'alimony',
        ).containsKey('mixed_variant'),
        isFalse,
      );
    });
  });

  group('Производство и долг', () {
    test('ОСП и «не знаю» у начальника отдела', () {
      const draft = IntakeDraft(
        enforcement: EnforcementDraft(
          status: EnforcementStatus.active,
          number: '12345/24/77001-ИП',
          ospName: 'ОСП по ЦАО',
          ospHeadName: FieldUnknown(),
          debtAmount: 450000,
          debtApproximate: true,
          hasCalcOrder: YesNoUnknown.no,
        ),
      );

      final patch = mapper.snapshot(draft).value;
      final enforcement = branch(patch, 'enforcement');

      expect(enforcement['status'], 'active');
      expect(enforcement['number'], '12345/24/77001-ИП');
      expect(branch(enforcement, 'osp'), {'name': 'ОСП по ЦАО'});
      expect(enforcement.containsKey('osp_head_name'), isTrue);
      expect(enforcement['osp_head_name'], isNull);
      expect(branch(patch, 'debt'), {
        'amount': 450000,
        'approximate': true,
        'has_calc_order': 'no',
      });
    });

    test('доменное «не знаю» статуса уходит значением контракта', () {
      const draft = IntakeDraft(
        enforcement: EnforcementDraft(status: EnforcementStatus.unknown),
      );

      expect(
        branch(mapper.snapshot(draft).value, 'enforcement')['status'],
        'unknown',
      );
    });
  });

  group('Патч одного шага', () {
    final draft = IntakeDraft(
      parties: const PartiesDraft(creditorFullName: 'Иванова Анна Петровна'),
      children: [
        ChildDraft(
          fullName: 'Иванов Пётр',
          birthDate: DateTime.parse('2018-05-01'),
        ),
      ],
      writ: const WritDraft(type: WritType.courtDecision),
      enforcement: const EnforcementDraft(debtAmount: 1000),
    );

    test('чужих полей не тянет — правка блока из S3', () {
      final patch = mapper.stepPatch(draft, IntakeStep.parties).value;

      expect(patch.keys, ['creditor']);
      expect(branch(patch, 'creditor'), {'full_name': 'Иванова Анна Петровна'});
    });

    test('шаг документа — обе его ветки, и только они', () {
      final patch = mapper.stepPatch(draft, IntakeStep.writ).value;

      expect(patch.keys, ['writ']);
    });

    test('версии схемы в патче шага нет: дело уже создано', () {
      final patch = mapper.stepPatch(draft, IntakeStep.children).value;

      expect(patch.containsKey('schema_version'), isFalse);
      expect(patch.containsKey('children'), isTrue);
    });

    test('шаг подач пока пуст — формы подачи ещё нет', () {
      expect(mapper.stepPatch(draft, IntakeStep.submissions).value, isEmpty);
    });
  });
}
