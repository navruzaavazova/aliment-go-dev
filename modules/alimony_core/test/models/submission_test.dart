import 'package:alimony_core/alimony_core.dart';
import 'package:test/test.dart';

void main() {
  _responseDetailsTests();

  group('Submission.id', () {
    final submission = Submission(
      templateId: 'req_ip_status_info',
      submittedAt: DateTime(2026, 9, 3),
      channel: SubmissionChannel.post,
    );

    test('с id — id в JSON и обратно', () {
      final withId = Submission(
        id: '3f1c2b9e-0a4d-4c55-9f1e-1b2c3d4e5f60',
        templateId: 'req_ip_status_info',
        submittedAt: DateTime(2026, 9, 3),
        channel: SubmissionChannel.post,
      );

      final json = withId.toJson();

      expect(json['id'], '3f1c2b9e-0a4d-4c55-9f1e-1b2c3d4e5f60');
      expect(Submission.fromJson(json), withId);
    });

    test('без id — ключа нет: сервер присвоит новый (D63)', () {
      expect(submission.toJson().containsKey('id'), isFalse);
    });

    test('старый JSON без id читается, id — null', () {
      final parsed = Submission.fromJson(const {
        'template_id': 'req_ip_status_info',
        'submitted_at': '2026-09-03',
        'channel': 'post',
        'delivered_at': null,
      });

      expect(parsed.id, isNull);
      expect(parsed, submission);
    });

    test('подачи с разными id не равны', () {
      final a = Submission.fromJson({...submission.toJson(), 'id': 'a'});
      final b = Submission.fromJson({...submission.toJson(), 'id': 'b'});

      expect(a, isNot(b));
    });
  });
}

void _responseDetailsTests() {
  group('Submission — реквизиты ответа (D65)', () {
    final full = Submission(
      templateId: 'pet_debt_calc',
      submittedAt: DateTime(2026, 9, 3),
      channel: SubmissionChannel.post,
      trackingNumber: '80084512345678',
      response: SubmissionResponse.refusal,
      responseAt: DateTime(2026, 10, 2),
      responseDocKind: ResponseDocKind.ruling,
      responseNumber: '77001/26/558812',
      responseEssence: ResponseEssence.refuseDebtCalc,
    );

    test('round trip по контракту', () {
      final json = full.toJson();

      expect(json['tracking_number'], '80084512345678');
      expect(json['response_doc_kind'], 'ruling');
      expect(json['response_number'], '77001/26/558812');
      expect(json['response_essence'], 'refuse_debt_calc');
      expect(json['response_essence_text'], isNull);
      expect(Submission.fromJson(json), full);
    });

    test('«иное» с текстом', () {
      final other = Submission.fromJson(const {
        'template_id': 'pet_address_visit',
        'submitted_at': '2026-09-03',
        'channel': 'in_person',
        'response': 'formal_reply',
        'response_doc_kind': 'other',
        'response_essence': 'other',
        'response_essence_text': 'Выход по адресу запланирован',
      });

      expect(other.responseDocKind, ResponseDocKind.other);
      expect(other.responseEssence, ResponseEssence.other);
      expect(other.responseEssenceText, 'Выход по адресу запланирован');
    });

    test('справка и уведомление — значения response, суть текстом (D67)', () {
      final certificate = Submission.fromJson(const {
        'template_id': 'pet_debt_calc',
        'submitted_at': '2026-09-03',
        'channel': 'in_person',
        'response': 'certificate',
        'response_at': '2026-10-02',
        'response_essence_text': 'Расчёт будет позже',
      });
      final notice = Submission.fromJson(const {
        'template_id': 'pet_debt_calc',
        'submitted_at': '2026-09-03',
        'channel': 'in_person',
        'response': 'notice',
        'response_at': '2026-10-02',
        'response_number': '77001/26/1',
      });

      expect(certificate.response, SubmissionResponse.certificate);
      expect(certificate.responseEssenceText, 'Расчёт будет позже');
      expect(certificate.toJson()['response'], 'certificate');
      expect(notice.response, SubmissionResponse.notice);
      expect(notice.responseNumber, '77001/26/1');
      expect(notice.toJson()['response'], 'notice');
    });

    test(
      'старые reply и вид документа certificate | notice → unknown (D67)',
      () {
        final parsed = Submission.fromJson(const {
          'template_id': 'pet_debt_calc',
          'submitted_at': '2026-09-03',
          'channel': 'in_person',
          'response': 'reply',
          'response_doc_kind': 'certificate',
        });
        final notice = Submission.fromJson(const {
          'template_id': 'pet_debt_calc',
          'submitted_at': '2026-09-03',
          'channel': 'in_person',
          'response': 'formal_reply',
          'response_doc_kind': 'notice',
        });

        expect(parsed.response, SubmissionResponse.unknown);
        expect(parsed.responseDocKind, ResponseDocKind.unknown);
        expect(notice.responseDocKind, ResponseDocKind.unknown);
      },
    );

    test('старая подача без новых полей читается, поля — null', () {
      final parsed = Submission.fromJson(const {
        'template_id': 'pet_debt_calc',
        'submitted_at': '2026-09-03',
        'channel': 'post',
        'response': 'refusal',
        'response_at': '2026-10-02',
      });

      expect(parsed.trackingNumber, isNull);
      expect(parsed.responseDocKind, isNull);
      expect(parsed.responseNumber, isNull);
      expect(parsed.responseEssence, isNull);
      expect(parsed.responseEssenceText, isNull);
    });

    test('неизвестные вид и суть → unknown, wireValue — null (D15)', () {
      final parsed = Submission.fromJson(const {
        'template_id': 'pet_debt_calc',
        'submitted_at': '2026-09-03',
        'channel': 'post',
        'response_doc_kind': 'letter',
        'response_essence': 'refuse_everything',
      });

      expect(parsed.responseDocKind, ResponseDocKind.unknown);
      expect(parsed.responseEssence, ResponseEssence.unknown);
      expect(ResponseDocKind.unknown.wireValue, isNull);
      expect(ResponseEssence.unknown.wireValue, isNull);
      expect(ResponseDocKind.ruling.wireValue, 'ruling');
      expect(ResponseEssence.refuseSearch.wireValue, 'refuse_search');
    });
  });
}
