import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/domain/entities/case.dart';
import 'package:case_data/domain/entities/case_status.dart';
import 'package:case_data/domain/entities/plan_status.dart';
import 'package:case_data/domain/entities/submission_due.dart';
import 'package:case_data/domain/entities/submission_tab.dart';
import 'package:case_data/domain/entities/submission_track.dart';
import 'package:case_data/domain/submission_tracks_summary.dart';
import 'package:flutter_test/flutter_test.dart';

Submission _submission(String? id) => Submission(
  id: id,
  templateId: 'req_ip_status_info',
  submittedAt: DateTime(2026, 9),
  channel: SubmissionChannel.inPerson,
);

SubmissionTrack _track(
  String id,
  SubmissionTrackState state, {
  DateTime? dueAt,
}) => SubmissionTrack(
  submissionId: id,
  state: state,
  deadlineKind: TrackDeadlineKind.workingDays,
  exitInPlan: false,
  dueAt: dueAt,
);

Case _case(List<SubmissionTrack> tracks, {List<String?>? ids}) => Case(
  id: 'case-1',
  title: 'Дело',
  status: CaseStatus.active,
  planStatus: PlanStatus.actual,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
  facts: Facts(
    submissions: [
      for (final id in ids ?? [for (final t in tracks) t.submissionId])
        _submission(id),
    ],
  ),
  submissionTracks: tracks,
);

void main() {
  group('SubmissionTracksSummary.tabOf', () {
    test('вкладка по state: sent и unknown — только «Все»', () {
      expect(
        {
          for (final state in SubmissionTrackState.values)
            state: SubmissionTracksSummary.tabOf(state),
        },
        {
          SubmissionTrackState.waiting: SubmissionTab.active,
          SubmissionTrackState.check: SubmissionTab.active,
          SubmissionTrackState.overdue: SubmissionTab.active,
          SubmissionTrackState.inTransit: SubmissionTab.active,
          SubmissionTrackState.appeal: SubmissionTab.active,
          SubmissionTrackState.closed: SubmissionTab.answered,
          SubmissionTrackState.reply: SubmissionTab.answered,
          SubmissionTrackState.fulfilled: SubmissionTab.answered,
          SubmissionTrackState.sent: null,
          SubmissionTrackState.unknown: null,
        },
      );
    });
  });

  group('SubmissionTracksSummary.of', () {
    test('нет подач — пусто, ближайшего срока нет', () {
      final summary = SubmissionTracksSummary.of(_case(const []));

      expect(summary.isEmpty, isTrue);
      expect(summary.total, 0);
      expect(summary.nearest, isNull);
    });

    test('счётчики вкладок и состояний', () {
      final summary = SubmissionTracksSummary.of(
        _case([
          _track('a', SubmissionTrackState.waiting),
          _track('b', SubmissionTrackState.overdue),
          _track('c', SubmissionTrackState.overdue),
          _track('d', SubmissionTrackState.closed),
          _track('e', SubmissionTrackState.sent),
        ]),
      );

      expect(summary.countIn(SubmissionTab.active), 3);
      expect(summary.countIn(SubmissionTab.answered), 1);
      expect(summary.countIn(SubmissionTab.all), 5);
      expect(summary.count(SubmissionTrackState.overdue), 2);
      expect(summary.count(SubmissionTrackState.check), 0);
      expect(summary.defaultTab, SubmissionTab.active);
    });

    test('только sent — активных и ответов нет, по умолчанию «С ответом»', () {
      final summary = SubmissionTracksSummary.of(
        _case([_track('a', SubmissionTrackState.sent)]),
      );

      expect(summary.isEmpty, isFalse);
      expect(summary.countIn(SubmissionTab.active), 0);
      expect(summary.countIn(SubmissionTab.answered), 0);
      expect(summary.countIn(SubmissionTab.all), 1);
      expect(summary.defaultTab, SubmissionTab.answered);
    });

    test('подача без id или без трека — unknown, только во «Все»', () {
      final summary = SubmissionTracksSummary.of(
        _case(
          [_track('a', SubmissionTrackState.waiting)],
          ids: ['a', null, 'no-track'],
        ),
      );

      expect(summary.count(SubmissionTrackState.unknown), 2);
      expect(summary.countIn(SubmissionTab.active), 1);
      expect(summary.total, 3);
    });

    test('ближайший срок — среди waiting, check, appeal', () {
      final summary = SubmissionTracksSummary.of(
        _case([
          _track(
            'a',
            SubmissionTrackState.waiting,
            dueAt: DateTime(2026, 10, 28),
          ),
          _track(
            'b',
            SubmissionTrackState.check,
            dueAt: DateTime(2026, 10, 19),
          ),
          _track(
            'c',
            SubmissionTrackState.overdue,
            dueAt: DateTime(2026, 9, 3),
          ),
          _track('d', SubmissionTrackState.closed, dueAt: DateTime(2026, 9, 2)),
        ]),
      );

      expect(
        summary.nearest,
        SubmissionDue(
          date: DateTime(2026, 10, 19),
          kind: SubmissionDueKind.response,
        ),
      );
    });

    test('ближе всех жалоба — вид appeal', () {
      final summary = SubmissionTracksSummary.of(
        _case([
          _track(
            'a',
            SubmissionTrackState.waiting,
            dueAt: DateTime(2026, 10, 28),
          ),
          _track(
            'b',
            SubmissionTrackState.appeal,
            dueAt: DateTime(2026, 10, 16),
          ),
          _track('c', SubmissionTrackState.inTransit),
        ]),
      );

      expect(
        summary.nearest,
        SubmissionDue(
          date: DateTime(2026, 10, 16),
          kind: SubmissionDueKind.appeal,
        ),
      );
    });
  });
}
