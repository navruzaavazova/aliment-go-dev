import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plan/domain/entities/submissions_entry.dart';

Case _case(List<SubmissionTrackState> states, {List<DateTime?>? dues}) => Case(
  id: 'case-1',
  title: 'Дело',
  status: CaseStatus.active,
  planStatus: PlanStatus.actual,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
  facts: Facts(
    submissions: [
      for (final (i, _) in states.indexed)
        Submission(
          id: 's$i',
          templateId: 'req_ip_status_info',
          submittedAt: DateTime(2026, 9),
          channel: SubmissionChannel.inPerson,
        ),
    ],
  ),
  submissionTracks: [
    for (final (i, state) in states.indexed)
      SubmissionTrack(
        submissionId: 's$i',
        state: state,
        deadlineKind: TrackDeadlineKind.workingDays,
        exitInPlan: false,
        dueAt: dues?[i],
      ),
  ],
);

void main() {
  group('SubmissionsEntry.of', () {
    test('подач нет — строки нет', () {
      expect(SubmissionsEntry.of(_case(const [])), isNull);
    });

    test('срок вышел — счёт просроченных', () {
      final entry = SubmissionsEntry.of(
        _case(const [
          SubmissionTrackState.overdue,
          SubmissionTrackState.overdue,
          SubmissionTrackState.waiting,
        ]),
      )!;

      expect(entry.isOverdue, isTrue);
      expect(entry.overdueCount, 2);
    });

    test('ждут ответа — waiting, check и в пути; sent не считается', () {
      final entry = SubmissionsEntry.of(
        _case(
          const [
            SubmissionTrackState.waiting,
            SubmissionTrackState.check,
            SubmissionTrackState.inTransit,
            SubmissionTrackState.sent,
          ],
          dues: [DateTime(2026, 10, 12), DateTime(2026, 10, 15), null, null],
        ),
      )!;

      expect(entry.isOverdue, isFalse);
      expect(entry.waitingCount, 3);
      expect(
        entry.nearest,
        SubmissionDue(
          date: DateTime(2026, 10, 12),
          kind: SubmissionDueKind.response,
        ),
      );
    });

    test('только «Направлено» — строка есть, ждущих нет', () {
      final entry = SubmissionsEntry.of(
        _case(const [SubmissionTrackState.sent]),
      )!;

      expect(entry.waitingCount, 0);
      expect(entry.nearest, isNull);
    });
  });
}
