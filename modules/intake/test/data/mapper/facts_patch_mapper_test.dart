import 'package:alimony_core/alimony_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/data/mapper/facts_patch_mapper.dart';
import 'package:intake/domain/entities/child_draft.dart';
import 'package:intake/domain/entities/debtor_draft.dart';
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

  Map<String, Object?> snapshot(IntakeDraft draft) =>
      mapper.snapshot(draft).value;

  group('Граница — пройденный шаг (D44)', () {
    test('непройденный шаг ключей не даёт', () {
      const draft = IntakeDraft(
        parties: PartiesDraft(creditorFullName: 'Иванова Анна Петровна'),
        writ: WritDraft(share: '1/4'),
      );

      expect(snapshot(draft), {'schema_version': 1});
    });

    test('на пройденном шаге уходят все поля: значение или null', () {
      final draft = IntakeDraft(
        completedSteps: const {IntakeStep.parties},
        parties: PartiesDraft(
          creditorFullName: 'Иванова Анна Петровна',
          debtorFullName: 'Иванов Иван Иванович',
          debtorBirthDate: FieldFilled(DateTime.parse('1988-03-12')),
          debtorAddressActual: const FieldUnknown(),
        ),
      );

      final patch = snapshot(draft);

      expect(branch(patch, 'creditor'), {
        'full_name': 'Иванова Анна Петровна',
        'address': null,
        'phone': null,
        'email': null,
      });
      expect(branch(patch, 'debtor'), {
        'full_name': 'Иванов Иван Иванович',
        'birth_date': '1988-03-12',
        'address_registration': null,
        // «Не знаю» и незаполненное на пройденном шаге — оба null.
        'address_actual': null,
      });
    });

    test(
      'пустая дата рождения должника уходит как «неизвестно» (SPEC S4.1)',
      () {
        const draft = IntakeDraft(completedSteps: {IntakeStep.parties});

        expect(branch(snapshot(draft), 'debtor')['birth_date'], isNull);
        expect(
          branch(snapshot(draft), 'debtor').containsKey('birth_date'),
          isTrue,
        );
      },
    );

    test('очищенное необязательное поле стирается на сервере', () {
      // Было «Москва, ул. Мира, 5», человек стёр — поле снова пустое.
      const draft = IntakeDraft(completedSteps: {IntakeStep.parties});

      final debtor = branch(snapshot(draft), 'debtor');

      expect(debtor.containsKey('address_actual'), isTrue);
      expect(debtor['address_actual'], isNull);
    });

    test('пустая и пробельная строка — не значение', () {
      const draft = IntakeDraft(
        completedSteps: {IntakeStep.parties},
        parties: PartiesDraft(
          creditorFullName: '  Иванова Анна  ',
          creditorAddress: '',
          creditorPhone: '   ',
        ),
      );

      final creditor = branch(snapshot(draft), 'creditor');

      expect(creditor['full_name'], 'Иванова Анна');
      expect(creditor['address'], isNull);
      expect(creditor['phone'], isNull);
    });

    test('снимок несёт версию схемы — по нему создаётся дело', () {
      expect(snapshot(const IntakeDraft())['schema_version'], 1);
    });
  });

  group('Дети', () {
    test('уходят массивом целиком — merge-patch заменяет массив', () {
      final draft = IntakeDraft(
        completedSteps: const {IntakeStep.children},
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

      expect(snapshot(draft)['children'], [
        {'full_name': 'Иванов Пётр', 'birth_date': '2018-05-01'},
        {'full_name': 'Иванова Мария', 'birth_date': '2012-12-31'},
      ]);
    });

    test(
      'на пройденном шаге пустой список уходит [] — удалённые стираются',
      () {
        const draft = IntakeDraft(completedSteps: {IntakeStep.children});

        expect(snapshot(draft)['children'], isEmpty);
        expect(snapshot(draft).containsKey('children'), isTrue);
      },
    );

    test('недозаполненные карточки не уезжают на сервер', () {
      final draft = IntakeDraft(
        completedSteps: const {IntakeStep.children},
        children: [
          ChildDraft(
            fullName: 'Иванов Пётр',
            birthDate: DateTime.parse('2018-05-01'),
          ),
          const ChildDraft(fullName: 'Без даты'),
          ChildDraft(fullName: ' ', birthDate: DateTime.parse('2015-01-01')),
        ],
      );

      expect((snapshot(draft)['children']! as List).length, 1);
    });

    test('непройденный шаг детей не трогает', () {
      expect(snapshot(const IntakeDraft()).containsKey('children'), isFalse);
    });
  });

  group('Исполнительный документ и алименты', () {
    test('enum уходит значением контракта, суммы и даты — как в схеме', () {
      final draft = IntakeDraft(
        completedSteps: const {IntakeStep.writ},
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

      final patch = snapshot(draft);

      expect(branch(patch, 'writ'), {
        'type': 'court_order',
        'issued_by': 'Судебный участок № 5',
        'issued_at': '2020-02-10',
        'number': '2-123/2020',
      });
      expect(branch(patch, 'alimony'), {
        'kind': 'fixed',
        'share': null,
        'fixed_amount': 12500,
        'fixed_since': '2024-01-01',
      });
    });

    test('смена «в долях» на «твёрдую сумму» стирает долю на сервере', () {
      const inShares = WritDraft(alimonyKind: AlimonyKind.share, share: '1/4');
      final draft = IntakeDraft(
        completedSteps: const {IntakeStep.writ},
        writ: inShares.withKind(AlimonyKind.fixed),
      );

      final alimony = branch(snapshot(draft), 'alimony');

      expect(alimony['kind'], 'fixed');
      expect(alimony.containsKey('share'), isTrue);
      expect(alimony['share'], isNull);
    });

    test('mixed_variant анкета не заполняет — ⏳ Q29', () {
      const draft = IntakeDraft(
        completedSteps: {IntakeStep.writ},
        writ: WritDraft(alimonyKind: AlimonyKind.mixed, share: '1/4'),
      );

      expect(
        branch(snapshot(draft), 'alimony').containsKey('mixed_variant'),
        isFalse,
      );
    });
  });

  group('Производство и долг', () {
    test('ОСП, «не знаю» у начальника отдела и долг', () {
      const draft = IntakeDraft(
        completedSteps: {IntakeStep.status, IntakeStep.enforcement},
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

      final patch = snapshot(draft);
      final enforcement = branch(patch, 'enforcement');

      expect(enforcement['status'], 'active');
      expect(enforcement['number'], '12345/24/77001-ИП');
      expect(branch(enforcement, 'osp'), {
        'name': 'ОСП по ЦАО',
        'address': null,
      });
      expect(enforcement['osp_head_name'], isNull);
      expect(branch(patch, 'debt'), {
        'amount': 450000,
        'approximate': true,
        'period': null,
        'has_calc_order': 'no',
        'calc_date': null,
        'calc_requested': null,
      });
    });

    test('регион, ФССП, период «по сегодня» и дата постановления', () {
      final draft = IntakeDraft(
        completedSteps: const {IntakeStep.enforcement},
        enforcement: EnforcementDraft(
          status: EnforcementStatus.active,
          region: '77',
          inFsspDatabase: YesNoUnknown.yes,
          debtAmount: 300000,
          debtPeriodFrom: DateTime.parse('2023-01-01'),
          debtPeriodToToday: true,
          hasCalcOrder: YesNoUnknown.yes,
          calcDate: DateTime.parse('2024-07-15'),
        ),
      );

      final patch = snapshot(draft);
      final enforcement = branch(patch, 'enforcement');
      final debt = branch(patch, 'debt');

      expect(enforcement['region'], '77');
      expect(enforcement['in_fssp_database'], 'yes');
      expect(debt['period'], {'from': '2023-01-01', 'to': null});
      expect(debt['calc_date'], '2024-07-15');
      expect(debt.containsKey('calc_requested'), isTrue);
      expect(debt['calc_requested'], isNull);
    });

    test('период «с — по» и «запрашивали помесячный расчёт»', () {
      final draft = IntakeDraft(
        completedSteps: const {IntakeStep.enforcement},
        enforcement: EnforcementDraft(
          debtPeriodFrom: DateTime.parse('2023-01-01'),
          debtPeriodTo: DateTime.parse('2024-06-30'),
          hasCalcOrder: YesNoUnknown.unknown,
          calcRequested: YesNoUnknown.no,
        ),
      );

      final debt = branch(snapshot(draft), 'debt');

      expect(debt['period'], {'from': '2023-01-01', 'to': '2024-06-30'});
      expect(debt['calc_requested'], 'no');
      expect(debt['calc_date'], isNull);
    });

    test('скрытое ветвлением уходит null, а не пропадает (D44)', () {
      final filled = EnforcementDraft(
        status: EnforcementStatus.active,
        inFsspDatabase: YesNoUnknown.yes,
        hasCalcOrder: YesNoUnknown.no,
        calcRequested: YesNoUnknown.yes,
      );
      final draft = IntakeDraft(
        completedSteps: const {IntakeStep.enforcement},
        enforcement: filled
            .withStatus(EnforcementStatus.notOpened)
            .withCalcOrder(YesNoUnknown.yes),
      );

      final patch = snapshot(draft);
      final enforcement = branch(patch, 'enforcement');
      final debt = branch(patch, 'debt');

      expect(enforcement.containsKey('in_fssp_database'), isTrue);
      expect(enforcement['in_fssp_database'], isNull);
      expect(enforcement['region'], isNull);
      expect(debt.containsKey('calc_requested'), isTrue);
      expect(debt['calc_requested'], isNull);
    });

    test('смена «возбуждено» на «не возбуждено» стирает поля производства', () {
      final opened = EnforcementDraft(
        status: EnforcementStatus.active,
        number: '12345/24/77001-ИП',
        openedAt: DateTime.parse('2024-03-01'),
        ospName: 'ОСП по ЦАО',
        bailiffName: 'Сидоров С. С.',
      );
      final draft = IntakeDraft(
        completedSteps: const {IntakeStep.status, IntakeStep.enforcement},
        enforcement: opened.withStatus(EnforcementStatus.notOpened),
      );

      final enforcement = branch(snapshot(draft), 'enforcement');

      expect(enforcement['status'], 'not_opened');
      expect(enforcement['number'], isNull);
      expect(enforcement['opened_at'], isNull);
      expect(enforcement['bailiff_name'], isNull);
      expect(branch(enforcement, 'osp')['name'], 'ОСП по ЦАО');
    });

    test('доменное «не знаю» статуса уходит значением контракта', () {
      const draft = IntakeDraft(
        completedSteps: {IntakeStep.status, IntakeStep.enforcement},
        enforcement: EnforcementDraft(status: EnforcementStatus.unknown),
      );

      expect(branch(snapshot(draft), 'enforcement')['status'], 'unknown');
    });
  });

  group('О должнике (S4.6, D64)', () {
    test('все поля шага: значения контракта, «не знаю» — unknown', () {
      final draft = IntakeDraft(
        completedSteps: const {IntakeStep.debtor},
        debtor: DebtorDraft(
          wanted: YesNoUnknown.no,
          hidingSigns: HidingSigns.bailiffSaysMissing,
          employment: Employment.officialAndPension,
          hasProperty: HasProperty.unknown,
          newMarriage: YesNoUnknown.yes,
          spouseProperty: YesNoUnknown.yes,
          spousePropertyKinds: const [
            SpousePropertyKind.apartment,
            SpousePropertyKind.dacha,
          ],
          drivesCar: YesNoUnknown.unknown,
          administrativeStatus: YesNoUnknown.yes,
          administrativeDate: DateTime.parse('2024-02-20'),
          worksServed: WorksServed.notAssigned,
          criminalStatus: YesNoUnknown.no,
          documentsOnHand: const [
            DocumentOnHand.openingOrder,
            DocumentOnHand.complaintsAndReplies,
          ],
        ),
      );

      final patch = snapshot(draft);

      expect(branch(patch, 'debtor_profile'), {
        'wanted': 'no',
        'hiding_signs': 'bailiff_says_missing',
        'employment': 'official_and_pension',
        'has_property': 'unknown',
        'new_marriage': 'yes',
        'spouse_property': 'yes',
        'spouse_property_kinds': ['apartment', 'dacha'],
        'drives_car': 'unknown',
      });
      expect(branch(patch, 'liability'), {
        'administrative': {
          'status': 'yes',
          'date': '2024-02-20',
          'works_served': 'not_assigned',
        },
        'criminal': {'status': 'no'},
      });
      expect(branch(patch, 'bailiff_work'), {
        'documents_on_hand': ['opening_order', 'complaints_and_replies'],
      });
    });

    test('шаг пройден пустым — все поля null: модель уточнит на S7', () {
      const draft = IntakeDraft(completedSteps: {IntakeStep.debtor});

      final patch = snapshot(draft);

      expect(branch(patch, 'debtor_profile'), {
        'wanted': null,
        'hiding_signs': null,
        'employment': null,
        'has_property': null,
        'new_marriage': null,
        'spouse_property': null,
        'spouse_property_kinds': null,
        'drives_car': null,
      });
      expect(branch(patch, 'liability'), {
        'administrative': {'status': null, 'date': null, 'works_served': null},
        'criminal': {'status': null},
      });
      expect(branch(patch, 'bailiff_work'), {'documents_on_hand': null});
    });

    test('скрытое ветвлением уходит null, а не пропадает (D44, D47)', () {
      final draft = IntakeDraft(
        completedSteps: const {IntakeStep.debtor},
        debtor:
            DebtorDraft(
                  wanted: YesNoUnknown.no,
                  hidingSigns: HidingSigns.selfHiding,
                  newMarriage: YesNoUnknown.yes,
                  spouseProperty: YesNoUnknown.yes,
                  spousePropertyKinds: const [SpousePropertyKind.car],
                  administrativeStatus: YesNoUnknown.yes,
                  administrativeDate: DateTime.parse('2024-02-20'),
                  worksServed: WorksServed.yes,
                  criminalStatus: YesNoUnknown.yes,
                )
                .withWanted(YesNoUnknown.yes)
                .withNewMarriage(YesNoUnknown.no)
                .withAdministrative(YesNoUnknown.unknown),
      );

      final patch = snapshot(draft);
      final profile = branch(patch, 'debtor_profile');

      expect(profile, containsPair('wanted', 'yes'));
      expect(profile, containsPair('hiding_signs', null));
      expect(profile, containsPair('new_marriage', 'no'));
      expect(profile, containsPair('spouse_property', null));
      expect(profile, containsPair('spouse_property_kinds', null));
      expect(branch(patch, 'liability'), {
        'administrative': {
          'status': 'unknown',
          'date': null,
          'works_served': null,
        },
        // 157 УК без 5.35.1 «да» — null, `no` не подставляем.
        'criminal': {'status': null},
      });
    });

    test('«Ничего нет» — пустой список, а не null: модель не переспросит', () {
      final draft = IntakeDraft(
        completedSteps: const {IntakeStep.debtor},
        debtor: const DebtorDraft().withNoDocuments(isNone: true),
      );

      final work = branch(snapshot(draft), 'bailiff_work');

      expect(work.containsKey('documents_on_hand'), isTrue);
      expect(work['documents_on_hand'], isEmpty);
    });

    test('чужие ключи веток патч не трогает — их пишет ход', () {
      const draft = IntakeDraft(completedSteps: {IntakeStep.debtor});

      final patch = snapshot(draft);

      expect(
        branch(patch, 'debtor_profile').keys,
        isNot(contains(anyOf('abroad', 'is_entrepreneur', 'new_children'))),
      );
      expect(branch(patch, 'bailiff_work').keys, ['documents_on_hand']);
      expect(branch(patch, 'liability').keys, ['administrative', 'criminal']);
    });

    test('непройденный шаг ключей не даёт, даже если ответы есть', () {
      const draft = IntakeDraft(
        completedSteps: {IntakeStep.enforcement},
        debtor: DebtorDraft(employment: Employment.pension),
      );

      final patch = snapshot(draft);

      expect(patch.containsKey('debtor_profile'), isFalse);
      expect(patch.containsKey('liability'), isFalse);
      expect(patch.containsKey('bailiff_work'), isFalse);
    });
  });

  group('Подачи (D59)', () {
    test('уходят массивом целиком, с датами и видом отказа', () {
      final draft = IntakeDraft(
        completedSteps: const {IntakeStep.submissions},
        submissions: [
          Submission(
            templateId: 'req_ip_status_info',
            submittedAt: DateTime.parse('2024-06-01'),
            deliveredAt: DateTime.parse('2024-06-01'),
            channel: SubmissionChannel.inPerson,
          ),
          Submission(
            templateId: 'req_koap_5_35_1',
            submittedAt: DateTime.parse('2024-08-10'),
            deliveredAt: DateTime.parse('2024-08-14'),
            channel: SubmissionChannel.post,
            response: SubmissionResponse.refusal,
            responseAt: DateTime.parse('2024-09-02'),
            refusalKind: RefusalKind.motivated,
            trackingNumber: '80084512345678',
            responseDocKind: ResponseDocKind.ruling,
            responseNumber: '77001/24/1',
            responseEssence: ResponseEssence.other,
            responseEssenceText: 'Не наш участок',
          ),
        ],
      );

      expect(snapshot(draft)['submissions'], [
        {
          'template_id': 'req_ip_status_info',
          'submitted_at': '2024-06-01',
          'channel': 'in_person',
          'delivered_at': '2024-06-01',
          'response': 'none',
          'response_at': null,
          'refusal_kind': null,
          'tracking_number': null,
          'response_doc_kind': null,
          'response_number': null,
          'response_essence': null,
          'response_essence_text': null,
        },
        {
          'template_id': 'req_koap_5_35_1',
          'submitted_at': '2024-08-10',
          'channel': 'post',
          'delivered_at': '2024-08-14',
          'response': 'refusal',
          'response_at': '2024-09-02',
          'refusal_kind': 'motivated',
          'tracking_number': '80084512345678',
          'response_doc_kind': 'ruling',
          'response_number': '77001/24/1',
          'response_essence': 'other',
          'response_essence_text': 'Не наш участок',
        },
      ]);
    });

    test('пройденный шаг без подач — [], удалённые стираются на сервере', () {
      const draft = IntakeDraft(completedSteps: {IntakeStep.submissions});

      expect(snapshot(draft).containsKey('submissions'), isTrue);
      expect(snapshot(draft)['submissions'], isEmpty);
    });

    test('непройденный шаг подач не трогает, даже если подачи есть', () {
      final draft = IntakeDraft(
        submissions: [
          Submission(
            templateId: 'req_ip_status_info',
            submittedAt: DateTime.parse('2024-06-01'),
            deliveredAt: DateTime.parse('2024-06-01'),
            channel: SubmissionChannel.inPerson,
          ),
        ],
      );

      expect(snapshot(draft).containsKey('submissions'), isFalse);
    });
  });

  group('Шаг статуса и ветки (AG-0034, D73)', () {
    test('пройден только шаг статуса — в enforcement один статус', () {
      const draft = IntakeDraft(
        completedSteps: {IntakeStep.status},
        enforcement: EnforcementDraft(status: EnforcementStatus.active),
      );

      final patch = snapshot(draft);

      expect(patch['enforcement'], {'status': 'active'});
      expect(patch.containsKey('debt'), isFalse);
      expect(patch.containsKey('debtor_profile'), isFalse);
      expect(patch.containsKey('submissions'), isFalse);
    });

    test('статус не пройден — S4.4 уходит без статуса', () {
      const draft = IntakeDraft(
        completedSteps: {IntakeStep.enforcement},
        enforcement: EnforcementDraft(status: EnforcementStatus.active),
      );

      expect(
        branch(snapshot(draft), 'enforcement').containsKey('status'),
        isFalse,
      );
    });

    test('«не возбуждено»: «Подача листа», S4.6 — null, подачи — []', () {
      final draft = IntakeDraft(
        completedSteps: const {IntakeStep.status, IntakeStep.enforcement},
        enforcement: EnforcementDraft(
          status: EnforcementStatus.notOpened,
          region: '77',
          debtAmount: 5000,
          writSent: true,
          writChannel: SubmissionChannel.inPerson,
          writReceivedAt: DateTime.parse('2026-10-20'),
        ),
        // Остались от «возбуждено» в памяти — в патч не идут.
        debtor: const DebtorDraft(wanted: YesNoUnknown.yes),
      );

      final patch = snapshot(draft);
      final enforcement = branch(patch, 'enforcement');

      expect(enforcement['status'], 'not_opened');
      expect(enforcement['writ_sent'], isTrue);
      expect(enforcement['writ_channel'], 'in_person');
      expect(enforcement['writ_received_at'], '2026-10-20');
      expect(enforcement['closed_reason'], isNull);
      expect(branch(patch, 'debt')['has_calc_order'], isNull);
      expect(branch(patch, 'debtor_profile')['wanted'], isNull);
      expect(
        branch(branch(patch, 'liability'), 'administrative')['status'],
        isNull,
      );
      expect(branch(patch, 'bailiff_work')['documents_on_hand'], isNull);
      expect(patch['submissions'], isEmpty);
    });

    test('«окончено»: вопросы окончания, сумма 0, «Подачи листа» нет', () {
      const draft = IntakeDraft(
        completedSteps: {IntakeStep.status, IntakeStep.enforcement},
        enforcement: EnforcementDraft(
          status: EnforcementStatus.closed,
          region: '77',
          debtAmount: 0,
          closedReason: ClosedReason.actualExecution,
          writLost: WritLost.no,
          closingOrderOnHand: YesNoUnknown.unknown,
        ),
      );

      final patch = snapshot(draft);
      final enforcement = branch(patch, 'enforcement');

      expect(enforcement['closed_reason'], 'actual_execution');
      expect(enforcement['writ_lost'], 'no');
      expect(enforcement['closing_order_on_hand'], 'unknown');
      expect(enforcement['writ_sent'], isNull);
      expect(branch(patch, 'debt')['amount'], 0);
      expect(patch['submissions'], isEmpty);
    });

    test('«возбуждено»: S4.6 и подачи не пройдены — их ключей нет', () {
      const draft = IntakeDraft(
        completedSteps: {IntakeStep.status, IntakeStep.enforcement},
        enforcement: EnforcementDraft(status: EnforcementStatus.active),
      );

      final patch = snapshot(draft);

      expect(patch.containsKey('debtor_profile'), isFalse);
      expect(patch.containsKey('submissions'), isFalse);
    });

    test('после смены статуса снимок стирает S4.6 и подачи', () {
      final draft = IntakeDraft(
        completedSteps: const {
          IntakeStep.status,
          IntakeStep.enforcement,
          IntakeStep.debtor,
          IntakeStep.submissions,
        },
        enforcement: const EnforcementDraft(status: EnforcementStatus.active),
        debtor: const DebtorDraft(wanted: YesNoUnknown.yes),
        submissions: [
          Submission(
            templateId: 'req_ip_status_info',
            submittedAt: DateTime(2026, 9),
            channel: SubmissionChannel.post,
          ),
        ],
      ).withStatusChanged(EnforcementStatus.closed);

      final patch = snapshot(draft);

      expect(branch(patch, 'enforcement')['status'], 'closed');
      expect(branch(patch, 'debtor_profile')['wanted'], isNull);
      expect(patch['submissions'], isEmpty);
    });
  });
}
