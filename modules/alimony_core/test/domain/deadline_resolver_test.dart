import 'package:alimony_core/alimony_core.dart';
import 'package:test/test.dart';

const _templateId = 'req_ip_status_info';

const _workingDays = Deadline(
  kind: DeadlineKind.workingDays,
  value: 16,
  from: DeadlineFrom.delivery,
  submissionTemplateId: _templateId,
);

Submission _submission({
  DateTime? submittedAt,
  DateTime? deliveredAt,
  SubmissionResponse response = SubmissionResponse.none,
  DateTime? responseAt,
  String templateId = _templateId,
}) => Submission(
  templateId: templateId,
  submittedAt: submittedAt ?? DateTime(2026, 9),
  channel: SubmissionChannel.inPerson,
  deliveredAt: deliveredAt,
  response: response,
  responseAt: responseAt,
);

void main() {
  final resolver = DeadlineResolver(WorkingDayCalendar.ru());

  group('DeadlineResolver', () {
    test('от вручения — N-й рабочий день после delivered_at', () {
      final facts = Facts(
        submissions: [_submission(deliveredAt: DateTime(2026, 9, 3))],
      );

      expect(resolver.resolve(_workingDays, facts), DateTime(2026, 9, 25));
    });

    test('без submission_template_id — null', () {
      const deadline = Deadline(
        kind: DeadlineKind.workingDays,
        value: 16,
        from: DeadlineFrom.delivery,
      );
      final facts = Facts(
        submissions: [_submission(deliveredAt: DateTime(2026, 9, 3))],
      );

      expect(resolver.resolve(deadline, facts), isNull);
    });

    test('подачи с таким template_id нет — null', () {
      final facts = Facts(
        submissions: [
          _submission(
            templateId: 'pet_travel_ban',
            deliveredAt: DateTime(2026, 9, 3),
          ),
        ],
      );

      expect(resolver.resolve(_workingDays, facts), isNull);
    });

    test('нет delivered_at — null', () {
      final facts = Facts(submissions: [_submission()]);

      expect(resolver.resolve(_workingDays, facts), isNull);
    });

    test('несколько подач — берётся самая свежая по submitted_at', () {
      final facts = Facts(
        submissions: [
          _submission(
            submittedAt: DateTime(2026, 9, 10),
            deliveredAt: DateTime(2026, 9, 10),
          ),
          _submission(
            submittedAt: DateTime(2026, 8),
            deliveredAt: DateTime(2026, 8, 3),
          ),
        ],
      );

      // 10.09 (чт) + 16 рабочих = 02.10 (пт).
      expect(resolver.resolve(_workingDays, facts), DateTime(2026, 10, 2));
    });

    test('from: refusal — от response_at, если ответ — отказ', () {
      const deadline = Deadline(
        kind: DeadlineKind.workingDays,
        value: 10,
        from: DeadlineFrom.refusal,
        submissionTemplateId: _templateId,
      );
      final refused = Facts(
        submissions: [
          _submission(
            deliveredAt: DateTime(2026, 9),
            response: SubmissionResponse.refusal,
            responseAt: DateTime(2026, 9, 18),
          ),
        ],
      );
      final replied = Facts(
        submissions: [
          _submission(
            deliveredAt: DateTime(2026, 9),
            response: SubmissionResponse.formalReply,
            responseAt: DateTime(2026, 9, 18),
          ),
        ],
      );
      final refusedNoDate = Facts(
        submissions: [
          _submission(
            deliveredAt: DateTime(2026, 9),
            response: SubmissionResponse.refusal,
          ),
        ],
      );

      // 18.09 (пт) + 10 рабочих = 02.10 (пт).
      expect(resolver.resolve(deadline, refused), DateTime(2026, 10, 2));
      expect(resolver.resolve(deadline, replied), isNull);
      expect(resolver.resolve(deadline, refusedNoDate), isNull);
    });

    test('calendar_days — сутки без календаря', () {
      const deadline = Deadline(
        kind: DeadlineKind.calendarDays,
        value: 10,
        from: DeadlineFrom.delivery,
        submissionTemplateId: _templateId,
      );
      final facts = Facts(
        submissions: [_submission(deliveredAt: DateTime(2026, 12, 28))],
      );

      expect(resolver.resolve(deadline, facts), DateTime(2027, 1, 7));
    });

    test('дата вне календаря — null', () {
      final facts = Facts(
        submissions: [_submission(deliveredAt: DateTime(2026, 12, 20))],
      );

      expect(resolver.resolve(_workingDays, facts), isNull);
    });

    test('неизвестные kind или from — null', () {
      final facts = Facts(
        submissions: [_submission(deliveredAt: DateTime(2026, 9, 3))],
      );
      const unknownKind = Deadline(
        kind: DeadlineKind.unknown,
        value: 16,
        from: DeadlineFrom.delivery,
        submissionTemplateId: _templateId,
      );
      const unknownFrom = Deadline(
        kind: DeadlineKind.workingDays,
        value: 16,
        from: DeadlineFrom.unknown,
        submissionTemplateId: _templateId,
      );

      expect(resolver.resolve(unknownKind, facts), isNull);
      expect(resolver.resolve(unknownFrom, facts), isNull);
    });
    group('DeadlineResolver.dueAfterDelivery', () {
      final delivered = DateTime(2026, 9, 3);

      test('working_days от вручения — N-й рабочий день', () {
        expect(
          resolver.dueAfterDelivery(_workingDays, delivered),
          DateTime(2026, 9, 25),
        );
      });

      test('calendar_days от вручения — N суток, выходные считаются', () {
        const deadline = Deadline(
          kind: DeadlineKind.calendarDays,
          value: 10,
          from: DeadlineFrom.delivery,
        );

        expect(
          resolver.dueAfterDelivery(deadline, delivered),
          DateTime(2026, 9, 13),
        );
      });

      test('calendar_days меньше суток — null', () {
        const deadline = Deadline(
          kind: DeadlineKind.calendarDays,
          value: 0,
          from: DeadlineFrom.delivery,
        );

        expect(resolver.dueAfterDelivery(deadline, delivered), isNull);
      });

      test('от отказа — null', () {
        const deadline = Deadline(
          kind: DeadlineKind.workingDays,
          value: 10,
          from: DeadlineFrom.refusal,
        );

        expect(resolver.dueAfterDelivery(deadline, delivered), isNull);
      });

      test('неизвестные kind или from — null', () {
        const unknownKind = Deadline(
          kind: DeadlineKind.unknown,
          value: 16,
          from: DeadlineFrom.delivery,
        );
        const unknownFrom = Deadline(
          kind: DeadlineKind.workingDays,
          value: 16,
          from: DeadlineFrom.unknown,
        );

        expect(resolver.dueAfterDelivery(unknownKind, delivered), isNull);
        expect(resolver.dueAfterDelivery(unknownFrom, delivered), isNull);
      });

      test('вне календаря — null', () {
        expect(
          resolver.dueAfterDelivery(_workingDays, DateTime(2026, 12, 20)),
          isNull,
        );
      });
    });
  });
}
