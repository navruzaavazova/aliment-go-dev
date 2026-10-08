import 'package:alimony_core/alimony_core.dart';
import 'package:test/test.dart';

const _templateId = 'req_ip_status_info';

Submission _submission(
  DateTime submittedAt, {
  String templateId = _templateId,
  SubmissionChannel channel = SubmissionChannel.inPerson,
}) => Submission(
  templateId: templateId,
  submittedAt: submittedAt,
  channel: channel,
  deliveredAt: submittedAt,
);

void main() {
  group('PlanSubmissions.latestSince', () {
    test('подача в день плана — подача плана', () {
      final submission = _submission(DateTime(2026, 10, 8));

      expect(
        PlanSubmissions.latestSince(
          [submission],
          _templateId,
          DateTime(2026, 10, 8, 23, 59),
        ),
        submission,
      );
    });

    test('подача до дня плана — история, null', () {
      expect(
        PlanSubmissions.latestSince(
          [_submission(DateTime(2026, 10, 7))],
          _templateId,
          DateTime(2026, 10, 8),
        ),
        isNull,
      );
    });

    test('created_at в UTC — день плана по местному времени', () {
      final createdAt = DateTime.utc(2026, 10, 8, 12);
      final local = createdAt.toLocal();
      final planDay = DateTime(local.year, local.month, local.day);
      final sameDay = _submission(planDay);
      final dayBefore = _submission(
        DateTime(planDay.year, planDay.month, planDay.day - 1),
      );

      expect(
        PlanSubmissions.latestSince([sameDay], _templateId, createdAt),
        sameDay,
      );
      expect(
        PlanSubmissions.latestSince([dayBefore], _templateId, createdAt),
        isNull,
      );
    });

    test('чужой template_id — null', () {
      expect(
        PlanSubmissions.latestSince(
          [_submission(DateTime(2026, 10, 9), templateId: 'pet_travel_ban')],
          _templateId,
          DateTime(2026, 10, 8),
        ),
        isNull,
      );
    });

    test('несколько подач — последняя по submitted_at', () {
      final later = _submission(DateTime(2026, 10, 12));

      expect(
        PlanSubmissions.latestSince(
          [
            _submission(DateTime(2026, 10, 5)),
            later,
            _submission(DateTime(2026, 10, 9)),
          ],
          _templateId,
          DateTime(2026, 10, 8),
        ),
        later,
      );
    });

    test('один день — последняя в списке', () {
      final last = _submission(
        DateTime(2026, 10, 9),
        channel: SubmissionChannel.post,
      );

      expect(
        PlanSubmissions.latestSince(
          [_submission(DateTime(2026, 10, 9)), last],
          _templateId,
          DateTime(2026, 10, 8),
        ),
        last,
      );
    });
  });

  group('PlanSubmissions.latest', () {
    test('без since — подачи до любого дня', () {
      final submission = _submission(DateTime(2020));

      expect(PlanSubmissions.latest([submission], _templateId), submission);
    });
  });
  group('PlanSubmissions.planDay', () {
    test('местная дата без времени', () {
      final createdAt = DateTime.utc(2026, 10, 8, 23, 30);
      final local = createdAt.toLocal();

      expect(
        PlanSubmissions.planDay(createdAt),
        DateTime(local.year, local.month, local.day),
      );
      expect(
        PlanSubmissions.planDay(DateTime(2026, 10, 8, 18, 45)),
        DateTime(2026, 10, 8),
      );
    });
  });
}
