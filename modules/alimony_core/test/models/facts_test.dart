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
          osp: const Osp(name: 'ОСП по ЦАО', address: 'Москва, ул. Садовая, 3'),
          bailiffName: 'Сидоров С. С.',
        ),
        debt: const Debt(
          amount: 450000,
          approximate: true,
          hasCalcOrder: YesNoUnknown.no,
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
        situation: const Situation(text: 'Пристав не отвечает полгода.'),
      );

      expect(Facts.fromJson(facts.toJson()), facts);
    });

    test('situation: разбирается текст, clarifications пропускаются', () {
      final facts = Facts.fromJson(const {
        'schema_version': 1,
        'situation': {
          'text': 'Пристав не отвечает полгода.',
          'clarifications': [
            {'question_id': 'q2_1', 'answer': 'unofficial'},
          ],
        },
      });

      expect(
        facts.situation,
        const Situation(text: 'Пристав не отвечает полгода.'),
      );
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
          'debtor_profile': {'employment': 'official'},
        });

        expect(parsed.toJson().containsKey('debtor_profile'), isFalse);
      },
    );
  });
}
