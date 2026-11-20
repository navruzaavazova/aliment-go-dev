import 'package:alimony_core/alimony_core.dart';
import 'package:test/test.dart';

void main() {
  group('Enum-поля контракта', () {
    test('неизвестное значение с сервера → unknown, а не падение (D15)', () {
      final writ = Writ.fromJson(const {'type': 'notary_agreement'});
      final alimony = Alimony.fromJson(const {'kind': 'hourly'});
      final enforcement = Enforcement.fromJson(const {'status': 'suspended'});
      final debt = Debt.fromJson(const {'has_calc_order': 'maybe'});
      final submission = Submission.fromJson(const {
        'template_id': 'req_open_enforcement',
        'submitted_at': '2024-06-01',
        'channel': 'courier',
        'response': 'partially',
        'refusal_kind': 'silent',
      });

      expect(writ.type, WritType.unknown);
      expect(alimony.kind, AlimonyKind.unknown);
      expect(enforcement.status, EnforcementStatus.unknown);
      expect(debt.hasCalcOrder, YesNoUnknown.unknown);
      expect(submission.channel, SubmissionChannel.unknown);
      expect(submission.response, SubmissionResponse.unknown);
      expect(submission.refusalKind, RefusalKind.unknown);
    });

    test(
      'null остаётся null: «не знаю» — не то же, что неизвестное значение',
      () {
        final writ = Writ.fromJson(const {'type': null});
        final debt = Debt.fromJson(const {'has_calc_order': null});
        final submission = Submission.fromJson(const {
          'template_id': 'req_koap_5_35_1',
          'submitted_at': '2024-06-01',
          'channel': 'post',
          'response': 'refusal',
          'refusal_kind': null,
        });

        expect(writ.type, isNull);
        expect(debt.hasCalcOrder, isNull);
        expect(submission.refusalKind, isNull);
      },
    );

    test('доменное «unknown» статуса производства читается как unknown', () {
      final enforcement = Enforcement.fromJson(const {'status': 'unknown'});

      expect(enforcement.status, EnforcementStatus.unknown);
      expect(enforcement.toJson()['status'], 'unknown');
    });

    test('известные значения round trip', () {
      final writ = Writ.fromJson(const {'type': 'court_decision'});
      final submission = Submission.fromJson(const {
        'template_id': 'complaint_osp_head',
        'submitted_at': '2024-06-01',
        'channel': 'in_person',
      });

      expect(writ.type, WritType.courtDecision);
      expect(writ.toJson()['type'], 'court_decision');
      expect(submission.channel, SubmissionChannel.inPerson);
      // `response` по контракту имеет default `none` — без ключа это он.
      expect(submission.response, SubmissionResponse.none);
      // Поле добавлено D59: подача без ключа — вида отказа нет.
      expect(submission.refusalKind, isNull);
    });

    test('вид отказа round trip', () {
      final submission = Submission.fromJson(const {
        'template_id': 'req_uk_157',
        'submitted_at': '2024-06-01',
        'channel': 'in_person',
        'response': 'refusal',
        'refusal_kind': 'motivated',
      });

      expect(submission.refusalKind, RefusalKind.motivated);
      expect(submission.toJson()['refusal_kind'], 'motivated');
    });
  });

  group('Enum-поля шага S4.6', () {
    test('неизвестное значение с сервера → unknown, а не падение (D15)', () {
      final profile = DebtorProfile.fromJson(const {
        'wanted': 'maybe',
        'hiding_signs': 'abroad',
        'employment': 'student',
        'has_property': 'crypto',
        'spouse_property_kinds': ['car', 'yacht'],
      });
      final administrative = AdministrativeLiability.fromJson(const {
        'status': 'pending',
        'works_served': 'replaced',
      });
      final work = BailiffWork.fromJson(const {
        'documents_on_hand': ['debt_calc', 'receipt'],
      });

      expect(profile.wanted, YesNoUnknown.unknown);
      expect(profile.hidingSigns, HidingSigns.unknown);
      expect(profile.employment, Employment.unknown);
      expect(profile.hasProperty, HasProperty.unknown);
      expect(profile.spousePropertyKinds, [
        SpousePropertyKind.car,
        SpousePropertyKind.unknown,
      ]);
      expect(administrative.status, YesNoUnknown.unknown);
      expect(administrative.worksServed, WorksServed.unknown);
      expect(work.documentsOnHand, [
        DocumentOnHand.debtCalc,
        DocumentOnHand.unknown,
      ]);
    });

    test('null остаётся null: ответа нет — не то же, что «не знаю»', () {
      final profile = DebtorProfile.fromJson(const {
        'employment': null,
        'has_property': null,
        'spouse_property_kinds': null,
      });

      expect(profile.employment, isNull);
      expect(profile.hasProperty, isNull);
      expect(profile.spousePropertyKinds, isNull);
    });

    test('значения контракта', () {
      expect(Employment.officialAndPension.wireValue, 'official_and_pension');
      expect(Employment.hiddenIncome.wireValue, 'hidden_income');
      expect(HidingSigns.bailiffSaysMissing.wireValue, 'bailiff_says_missing');
      expect(HidingSigns.selfHiding.wireValue, 'self_hiding');
      expect(HidingSigns.notAppearing.wireValue, 'not_appearing');
      expect(HasProperty.real.wireValue, 'real');
      expect(WorksServed.yes.wireValue, 'yes');
      expect(WorksServed.no.wireValue, 'no');
      expect(SpousePropertyKind.land.wireValue, 'land');
      expect(DocumentOnHand.openingOrder.wireValue, 'opening_order');
      expect(
        DocumentOnHand.complaintsAndReplies.wireValue,
        'complaints_and_replies',
      );
    });

    test('works_served без partial и not_assigned (К-36 б, D84)', () {
      expect(WorksServed.values, [
        WorksServed.yes,
        WorksServed.no,
        WorksServed.unknown,
      ]);
      for (final legacy in ['partial', 'not_assigned']) {
        final liability = AdministrativeLiability.fromJson({
          'works_served': legacy,
        });

        // Старое значение — «не знаю», а не падение.
        expect(liability.worksServed, WorksServed.unknown, reason: legacy);
      }
    });

    test('доменное «не знаю» уходит как есть, запасное — не уходит', () {
      expect(Employment.unknown.wireValue, 'unknown');
      expect(HidingSigns.unknown.wireValue, 'unknown');
      expect(HasProperty.unknown.wireValue, 'unknown');
      expect(WorksServed.unknown.wireValue, 'unknown');
      expect(SpousePropertyKind.unknown.wireValue, isNull);
      expect(DocumentOnHand.unknown.wireValue, isNull);
    });
  });

  group('Поля веток enforcement (AG-0034, D73)', () {
    test('round trip «Подачи листа» и вопросов окончания', () {
      final enforcement = Enforcement(
        status: EnforcementStatus.closed,
        writSent: true,
        writChannel: SubmissionChannel.post,
        writReceivedAt: DateTime(2026, 10, 20),
        closedReason: ClosedReason.sentToEmployer,
        writLost: WritLost.bailiffs,
        closingOrderOnHand: YesNoUnknown.no,
      );
      final json = enforcement.toJson();

      expect(json, containsPair('writ_sent', true));
      expect(json, containsPair('writ_channel', 'post'));
      expect(json, containsPair('writ_received_at', '2026-10-20'));
      expect(json, containsPair('closed_reason', 'sent_to_employer'));
      expect(json, containsPair('writ_lost', 'bailiffs'));
      expect(json, containsPair('closing_order_on_hand', 'no'));
      expect(Enforcement.fromJson(json), enforcement);
    });

    test('неизвестное значение → unknown, а не падение (D15)', () {
      final enforcement = Enforcement.fromJson(const {
        'writ_channel': 'courier',
        'closed_reason': 'death',
        'writ_lost': 'twice',
        'closing_order_on_hand': 'maybe',
      });

      expect(enforcement.writChannel, SubmissionChannel.unknown);
      expect(enforcement.closedReason, ClosedReason.unknown);
      expect(enforcement.writLost, WritLost.unknown);
      expect(enforcement.closingOrderOnHand, YesNoUnknown.unknown);
    });

    test('старое дело без новых ключей читается null', () {
      final enforcement = Enforcement.fromJson(const {'status': 'active'});

      expect(enforcement.writSent, isNull);
      expect(enforcement.writChannel, isNull);
      expect(enforcement.writReceivedAt, isNull);
      expect(enforcement.closedReason, isNull);
      expect(enforcement.writLost, isNull);
      expect(enforcement.closingOrderOnHand, isNull);
    });

    test('wireValue: «не знаю» основания уходит, запасное writ_lost — нет', () {
      expect(ClosedReason.unknown.wireValue, 'unknown');
      expect(ClosedReason.impossible.wireValue, 'impossible');
      expect(WritLost.no.wireValue, 'no');
      expect(WritLost.unknown.wireValue, isNull);
    });
  });

  test('isInactive — не возбуждено и окончено (D73)', () {
    expect(EnforcementStatus.notOpened.isInactive, isTrue);
    expect(EnforcementStatus.closed.isInactive, isTrue);
    expect(EnforcementStatus.active.isInactive, isFalse);
    expect(EnforcementStatus.unknown.isInactive, isFalse);
  });

  group('wireValue', () {
    test('значения контракта берутся из сгенерированной карты', () {
      expect(WritType.courtOrder.wireValue, 'court_order');
      expect(AlimonyKind.mixed.wireValue, 'mixed');
      expect(EnforcementStatus.notOpened.wireValue, 'not_opened');
      expect(SubmissionResponse.formalReply.wireValue, 'formal_reply');
      expect(SubmissionResponse.certificate.wireValue, 'certificate');
      expect(SubmissionResponse.notice.wireValue, 'notice');
      expect(RefusalKind.unmotivated.wireValue, 'unmotivated');
    });

    test('«unknown» вне контракта наружу не уходит', () {
      expect(WritType.unknown.wireValue, isNull);
      expect(AlimonyKind.unknown.wireValue, isNull);
      expect(SubmissionChannel.unknown.wireValue, isNull);
      expect(RefusalKind.unknown.wireValue, isNull);
    });

    test('«unknown» из контракта уходит как есть', () {
      expect(EnforcementStatus.unknown.wireValue, 'unknown');
      expect(YesNoUnknown.unknown.wireValue, 'unknown');
    });
  });
}
