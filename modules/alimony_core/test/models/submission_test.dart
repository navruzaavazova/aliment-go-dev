import 'package:alimony_core/alimony_core.dart';
import 'package:test/test.dart';

void main() {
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
