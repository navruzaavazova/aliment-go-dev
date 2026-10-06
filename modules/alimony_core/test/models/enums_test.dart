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

  group('wireValue', () {
    test('значения контракта берутся из сгенерированной карты', () {
      expect(WritType.courtOrder.wireValue, 'court_order');
      expect(AlimonyKind.mixed.wireValue, 'mixed');
      expect(EnforcementStatus.notOpened.wireValue, 'not_opened');
      expect(SubmissionResponse.formalReply.wireValue, 'formal_reply');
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
