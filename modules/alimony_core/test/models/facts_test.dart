import 'package:alimony_core/alimony_core.dart';
import 'package:test/test.dart';

void main() {
  group('Facts', () {
    test('round trip: заполненные факты переживают toJson → fromJson', () {
      final facts = Facts(
        creditor: const Creditor(
          fullName: 'Иванова Анна Петровна',
          address: 'Москва, ул. Ленина, 1',
          phone: '+79990000000',
          email: 'anna@example.com',
        ),
        debtor: Debtor(
          fullName: 'Иванов Иван Иванович',
          birthDate: DateTime.parse('1988-03-12'),
          addressRegistration: 'Москва, ул. Мира, 5',
        ),
        children: [
          Child(
            fullName: 'Иванов Пётр',
            birthDate: DateTime.parse('2018-05-01'),
          ),
          Child(
            fullName: 'Иванова Мария',
            birthDate: DateTime.parse('2012-12-31'),
          ),
        ],
        writ: Writ(
          type: WritType.courtOrder,
          issuedBy: 'Судебный участок № 5',
          issuedAt: DateTime.parse('2020-02-10'),
          number: '2-123/2020',
        ),
        alimony: Alimony(
          kind: AlimonyKind.mixed,
          share: '1/6',
          fixedAmount: 12500,
          fixedSince: DateTime.parse('2024-01-01'),
        ),
        enforcement: Enforcement(
          status: EnforcementStatus.active,
          number: '12345/24/77001-ИП',
          openedAt: DateTime.parse('2024-03-01'),
          region: '77',
          osp: const Osp(name: 'ОСП по ЦАО', address: 'Москва, ул. Садовая, 3'),
          bailiffName: 'Сидоров С. С.',
          inFsspDatabase: YesNoUnknown.yes,
        ),
        debt: Debt(
          amount: 450000,
          approximate: true,
          period: Period(from: DateTime.parse('2023-01-01')),
          hasCalcOrder: YesNoUnknown.no,
          calcRequested: YesNoUnknown.yes,
        ),
        submissions: [
          Submission(
            templateId: 'req_open_enforcement',
            submittedAt: DateTime.parse('2024-06-01'),
            channel: SubmissionChannel.inPerson,
            deliveredAt: DateTime.parse('2024-06-03'),
            response: SubmissionResponse.formalReply,
            responseAt: DateTime.parse('2024-07-01'),
          ),
          Submission(
            templateId: 'req_koap_5_35_1',
            submittedAt: DateTime.parse('2024-07-10'),
            channel: SubmissionChannel.post,
            deliveredAt: DateTime.parse('2024-07-15'),
            response: SubmissionResponse.refusal,
            responseAt: DateTime.parse('2024-08-01'),
            refusalKind: RefusalKind.unmotivated,
          ),
        ],
      );

      expect(Facts.fromJson(facts.toJson()), facts);
    });

    test('situation пропускается: текста в фактах нет (D72)', () {
      final facts = Facts.fromJson(const {
        'schema_version': 1,
        'situation': {
          'clarifications': [
            {'question_id': 'q2_1', 'answer': 'unofficial'},
          ],
        },
      });

      expect(facts, const Facts());
      expect(facts.toJson(), isNot(contains('situation')));
    });

    test('пустые факты — версия схемы и пустые массивы', () {
      const facts = Facts();

      expect(facts.schemaVersion, currentFactsSchemaVersion);
      expect(facts.children, isEmpty);
      expect(facts.submissions, isEmpty);
      expect(Facts.fromJson(const {'schema_version': 1}), facts);
    });

    test(
      'даты в JSON — одна дата без времени, как format: date в контракте',
      () {
        final facts = Facts(
          children: [
            Child(
              fullName: 'Иванов Пётр',
              birthDate: DateTime.parse('2018-05-01'),
            ),
          ],
        );

        final children = facts.toJson()['children'] as List<dynamic>;
        final child = children.first as Map<String, dynamic>;

        expect(child['birth_date'], '2018-05-01');
      },
    );

    // Различать их умеет черновик анкеты, а не факты (D44).
    test('read-модель не различает «не знаю» и «не заполнял»', () {
      final missingKey = Facts.fromJson(const {'schema_version': 1});
      final explicitNull = Facts.fromJson(const {
        'schema_version': 1,
        'debtor': null,
      });

      expect(missingKey, explicitNull);

      final unknownActualAddress = Facts.fromJson(const {
        'schema_version': 1,
        'debtor': {'address_actual': null},
      });

      expect(unknownActualAddress.debtor, isNotNull);
      expect(unknownActualAddress.debtor?.addressActual, isNull);
    });

    test('S4.4: новые поля производства и долга — в ключах контракта', () {
      final json = Facts(
        enforcement: const Enforcement(
          region: '50',
          inFsspDatabase: YesNoUnknown.no,
        ),
        debt: Debt(
          period: Period(
            from: DateTime.parse('2023-01-01'),
            to: DateTime.parse('2024-06-30'),
          ),
          hasCalcOrder: YesNoUnknown.yes,
          calcDate: DateTime.parse('2024-07-15'),
        ),
      ).toJson();

      expect(json['enforcement'], containsPair('region', '50'));
      expect(json['enforcement'], containsPair('in_fssp_database', 'no'));
      expect(
        json['debt'],
        containsPair('period', {'from': '2023-01-01', 'to': '2024-06-30'}),
      );
      expect(json['debt'], containsPair('calc_date', '2024-07-15'));
      expect(json['debt'], containsPair('calc_requested', null));
    });

    test('дело без новых полей S4.4 читается, поля пустые', () {
      final facts = Facts.fromJson(const {
        'schema_version': 1,
        'enforcement': {'status': 'active'},
        'debt': {'amount': 1000, 'has_calc_order': 'no'},
      });

      expect(facts.enforcement?.region, isNull);
      expect(facts.enforcement?.inFsspDatabase, isNull);
      expect(facts.debt?.period, isNull);
      expect(facts.debt?.calcDate, isNull);
      expect(facts.debt?.calcRequested, isNull);
    });

    test(
      'enforcement.ufssp — как osp, старое дело без него читается (D65)',
      () {
        final json = const Enforcement(
          ufssp: Ufssp(
            name: 'ГУФССП по Новосибирской области',
            address: 'Новосибирск, ул. Красный проспект, 86/1',
          ),
        ).toJson();
        final old = Enforcement.fromJson(const {'status': 'active'});

        expect(json['ufssp'], {
          'name': 'ГУФССП по Новосибирской области',
          'address': 'Новосибирск, ул. Красный проспект, 86/1',
        });
        expect(Enforcement.fromJson(json).ufssp?.address, contains('86/1'));
        expect(old.ufssp, isNull);
      },
    );

    test('S4.6: ветки о должнике разбираются по ключам контракта', () {
      final facts = Facts.fromJson(const {
        'schema_version': 1,
        'debtor_profile': {
          'wanted': 'no',
          'hiding_signs': 'bailiff_says_missing',
          'employment': 'official_and_pension',
          'has_property': 'both',
          'new_marriage': 'yes',
          'spouse_property': 'yes',
          'spouse_property_kinds': ['car', 'dacha'],
          'drives_car': 'unknown',
          // Поле хода: в модели его нет, разбор не падает.
          'abroad': 'no',
        },
        'liability': {
          'administrative': {
            'status': 'yes',
            'date': '2024-02-20',
            'works_served': 'no',
          },
          'criminal': {'status': 'no', 'punishment': null},
        },
        'bailiff_work': {
          'documents_on_hand': ['opening_order', 'complaints_and_replies'],
          'problems': ['inaction'],
        },
      });

      expect(
        facts.debtorProfile,
        const DebtorProfile(
          wanted: YesNoUnknown.no,
          hidingSigns: HidingSigns.bailiffSaysMissing,
          employment: Employment.officialAndPension,
          hasProperty: HasProperty.both,
          newMarriage: YesNoUnknown.yes,
          spouseProperty: YesNoUnknown.yes,
          spousePropertyKinds: [
            SpousePropertyKind.car,
            SpousePropertyKind.dacha,
          ],
          drivesCar: YesNoUnknown.unknown,
        ),
      );
      expect(
        facts.liability,
        Liability(
          administrative: AdministrativeLiability(
            status: YesNoUnknown.yes,
            date: DateTime.parse('2024-02-20'),
            worksServed: WorksServed.no,
          ),
          criminal: const CriminalLiability(status: YesNoUnknown.no),
        ),
      );
      expect(facts.bailiffWork?.documentsOnHand, [
        DocumentOnHand.openingOrder,
        DocumentOnHand.complaintsAndReplies,
      ]);
      expect(Facts.fromJson(facts.toJson()), facts);
    });

    test('known_info (AG-0048): туда и обратно, нет ключа — null', () {
      final facts = Facts.fromJson(const {
        'debtor_profile': {
          'known_info': 'Работает вахтой, есть автомобиль',
          'wanted': null,
        },
      });
      final without = Facts.fromJson(const {
        'debtor_profile': {'wanted': 'no'},
      });

      expect(
        facts.debtorProfile?.knownInfo,
        'Работает вахтой, есть автомобиль',
      );
      expect(
        (facts.toJson()['debtor_profile']
            as Map<String, dynamic>)['known_info'],
        'Работает вахтой, есть автомобиль',
      );
      expect(Facts.fromJson(facts.toJson()), facts);
      expect(without.debtorProfile?.knownInfo, isNull);
    });

    test('S4.6: «Ничего нет» — пустой список, а не отсутствие ответа', () {
      final answered = Facts.fromJson(const {
        'bailiff_work': {'documents_on_hand': <String>[]},
      });
      final unanswered = Facts.fromJson(const {
        'bailiff_work': {'documents_on_hand': null},
      });

      expect(answered.bailiffWork?.documentsOnHand, isEmpty);
      expect(unanswered.bailiffWork?.documentsOnHand, isNull);
    });

    test('дело без веток S4.6 читается, ветки пустые', () {
      final facts = Facts.fromJson(const {
        'schema_version': 1,
        'debt': {'amount': 1000},
      });
      final emptyBranches = Facts.fromJson(const {
        'debtor_profile': <String, Object?>{},
        'liability': <String, Object?>{},
        'bailiff_work': <String, Object?>{},
      });

      expect(facts.debtorProfile, isNull);
      expect(facts.liability, isNull);
      expect(facts.bailiffWork, isNull);
      expect(emptyBranches.debtorProfile, const DebtorProfile());
      expect(emptyBranches.liability, const Liability());
      expect(emptyBranches.bailiffWork, const BailiffWork());
    });

    test('порядок детей сохраняется — он же порядок в шапке документа', () {
      final facts = Facts(
        children: [
          Child(fullName: 'Первый', birthDate: DateTime.parse('2010-01-01')),
          Child(fullName: 'Второй', birthDate: DateTime.parse('2015-01-01')),
        ],
      );

      final parsed = Facts.fromJson(facts.toJson());

      expect(parsed.children.map((child) => child.fullName), [
        'Первый',
        'Второй',
      ]);
    });

    test(
      'ветки вне анкеты при разборе теряются — известное ограничение (D46)',
      () {
        final parsed = Facts.fromJson(const {
          'schema_version': 1,
          'payments': {'pays': 'irregular'},
          // Ветка S4.6 разобрана частично: поле хода в ней теряется.
          'debtor_profile': {'employment': 'official', 'abroad': 'no'},
        });
        final json = parsed.toJson();

        expect(json.containsKey('payments'), isFalse);
        expect(json['debtor_profile'], containsPair('employment', 'official'));
        expect(json['debtor_profile'], isNot(contains('abroad')));
      },
    );
  });
}
