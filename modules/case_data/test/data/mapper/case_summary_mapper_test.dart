import 'package:case_data/data/dto/case_summary_response.dart';
import 'package:case_data/data/mapper/case_summary_mapper.dart';
import 'package:case_data/domain/entities/case_digest.dart';
import 'package:case_data/domain/entities/case_status.dart';
import 'package:case_data/domain/entities/exit_reason.dart';
import 'package:case_data/domain/entities/nearest_reply.dart';
import 'package:case_data/domain/entities/next_action.dart';
import 'package:case_data/domain/entities/next_action_kind.dart';
import 'package:case_data/domain/entities/plan_status.dart';
import 'package:case_data/domain/entities/submission_track.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Map<String, dynamic> digestJson({
    String? debtor,
    int submissions = 0,
    Map<String, dynamic>? counts,
    Object? nearestReply,
    String? factsUpdatedAt,
  }) => {
    'debtor_short_name': debtor,
    'submissions': submissions,
    'counts':
        counts ??
        {
          'appeals': 0,
          'missing_data': 0,
          'ready_to_submit': 0,
          'awaiting_reply': 0,
        },
    'nearest_reply': nearestReply,
    'facts_updated_at': factsUpdatedAt,
  };

  Map<String, dynamic> summaryJson({Object? nextAction, Object? digest}) => {
    'id': 'case-1',
    'title': 'Алименты на Петра',
    'status': 'active',
    'plan_status': 'actual',
    'active_turn_id': null,
    'next_action': nextAction,
    'digest': digest ?? digestJson(),
    'created_at': '2026-10-01T09:00:00Z',
    'updated_at': '2026-10-02T09:00:00Z',
  };

  Map<String, dynamic> actionJson(String kind) => {
    'kind': kind,
    'turn_id': null,
    'submission_id': null,
    'exit_reason': null,
    'response_at': null,
    'template_id': null,
    'in_plan': null,
    'due_at': null,
    'deadline_kind': null,
    'deadline_total': null,
    'elapsed': null,
    'documents': null,
  };

  test('карточка дела — поля как пришли, next_action null — повода нет', () {
    final summary = CaseSummaryResponse.fromJson(summaryJson()).toEntity();

    expect(summary.id, 'case-1');
    expect(summary.title, 'Алименты на Петра');
    expect(summary.status, CaseStatus.active);
    expect(summary.planStatus, PlanStatus.actual);
    expect(summary.activeTurnId, isNull);
    expect(summary.nextAction, isNull);
    expect(summary.updatedAt, DateTime.parse('2026-10-02T09:00:00Z'));
  });

  test('сервер без next_action — null, а не падение', () {
    final json = summaryJson()..remove('next_action');

    expect(CaseSummaryResponse.fromJson(json).toEntity().nextAction, isNull);
  });

  test('response_overdue — подача, жалоба и местная дата срока', () {
    final summary = CaseSummaryResponse.fromJson(
      summaryJson(
        nextAction: {
          ...actionJson('response_overdue'),
          'turn_id': 'turn-1',
          'submission_id': 'sub-1',
          'template_id': 'complaint_osp_head',
          'in_plan': true,
          'due_at': '2026-10-10',
        },
      ),
    ).toEntity();

    expect(
      summary.nextAction,
      NextAction(
        kind: NextActionKind.responseOverdue,
        turnId: 'turn-1',
        submissionId: 'sub-1',
        templateId: 'complaint_osp_head',
        inPlan: true,
        dueAt: DateTime(2026, 10, 10),
      ),
    );
  });

  test('missing_data — число документов', () {
    final summary = CaseSummaryResponse.fromJson(
      summaryJson(
        nextAction: {
          ...actionJson('missing_data'),
          'turn_id': 'turn-1',
          'documents': 3,
        },
      ),
    ).toEntity();

    expect(summary.nextAction?.kind, NextActionKind.missingData);
    expect(summary.nextAction?.documents, 3);
  });

  test('все значения kind контракта разбираются, незнакомое — unknown', () {
    const kinds = {
      'response_overdue': NextActionKind.responseOverdue,
      'appeal_running': NextActionKind.appealRunning,
      'stop': NextActionKind.stop,
      'missing_data': NextActionKind.missingData,
      'ready_to_submit': NextActionKind.readyToSubmit,
      'plan_stale': NextActionKind.planStale,
      'something_new': NextActionKind.unknown,
    };

    for (final MapEntry(:key, :value) in kinds.entries) {
      final summary = CaseSummaryResponse.fromJson(
        summaryJson(nextAction: actionJson(key)),
      ).toEntity();

      expect(summary.nextAction?.kind, value, reason: key);
    }
  });

  test('rank — по убыванию срочности SPEC §3, unknown последним', () {
    final ordered = [...NextActionKind.values]
      ..sort((a, b) => a.rank.compareTo(b.rank));

    expect(ordered, [
      NextActionKind.responseOverdue,
      NextActionKind.appealRunning,
      NextActionKind.stop,
      NextActionKind.missingData,
      NextActionKind.readyToSubmit,
      NextActionKind.planStale,
      NextActionKind.unknown,
    ]);
  });

  test('appeal_running — вид выхода, дата ответа и прогресс срока жалобы', () {
    final summary = CaseSummaryResponse.fromJson(
      summaryJson(
        nextAction: {
          ...actionJson('appeal_running'),
          'submission_id': 'sub-2',
          'exit_reason': 'ruling',
          'response_at': '2026-10-05',
          'template_id': 'complaint_court',
          'in_plan': false,
          'due_at': '2026-10-15',
          'deadline_kind': 'calendar_days',
          'deadline_total': 10,
          'elapsed': 4,
        },
      ),
    ).toEntity();

    expect(
      summary.nextAction,
      NextAction(
        kind: NextActionKind.appealRunning,
        submissionId: 'sub-2',
        exitReason: ExitReason.ruling,
        responseAt: DateTime(2026, 10, 5),
        templateId: 'complaint_court',
        inPlan: false,
        dueAt: DateTime(2026, 10, 15),
        deadlineKind: TrackDeadlineKind.calendarDays,
        deadlineTotal: 10,
        elapsed: 4,
      ),
    );
  });

  test(
    'все значения exit_reason контракта разбираются, незнакомое — unknown',
    () {
      const reasons = {
        'refusal': ExitReason.refusal,
        'ruling': ExitReason.ruling,
        'formal_reply': ExitReason.formalReply,
        'certificate': ExitReason.certificate,
        'notice': ExitReason.notice,
        'something_new': ExitReason.unknown,
      };

      for (final MapEntry(:key, :value) in reasons.entries) {
        final summary = CaseSummaryResponse.fromJson(
          summaryJson(
            nextAction: {...actionJson('appeal_running'), 'exit_reason': key},
          ),
        ).toEntity();

        expect(summary.nextAction?.exitReason, value, reason: key);
      }
    },
  );

  test('digest — имя должника, подачи, счётчики и ближайший срок', () {
    final summary = CaseSummaryResponse.fromJson(
      summaryJson(
        digest: digestJson(
          debtor: 'Иванов П. С.',
          submissions: 4,
          counts: {
            'appeals': 1,
            'missing_data': 2,
            'ready_to_submit': 3,
            'awaiting_reply': 2,
          },
          nearestReply: {
            'submission_id': 'sub-3',
            'due_at': '2026-10-12',
            'deadline_kind': 'working_days',
            'deadline_total': 16,
            'elapsed': 5,
          },
          factsUpdatedAt: '2026-10-03T10:00:00Z',
        ),
      ),
    ).toEntity();

    expect(
      summary.digest,
      CaseDigest(
        debtorShortName: 'Иванов П. С.',
        submissions: 4,
        counts: const CaseCounts(
          appeals: 1,
          missingData: 2,
          readyToSubmit: 3,
          awaitingReply: 2,
        ),
        nearestReply: NearestReply(
          submissionId: 'sub-3',
          dueAt: DateTime(2026, 10, 12),
          deadlineKind: TrackDeadlineKind.workingDays,
          deadlineTotal: 16,
          elapsed: 5,
        ),
        factsUpdatedAt: DateTime.parse('2026-10-03T10:00:00Z'),
      ),
    );
  });

  test('digest черновика — нули, имени и ближайшего срока нет', () {
    final summary = CaseSummaryResponse.fromJson(summaryJson()).toEntity();

    expect(summary.digest, CaseDigest.empty);
    expect(summary.digest.debtorShortName, isNull);
    expect(summary.digest.nearestReply, isNull);
  });

  test('сервер без digest или без counts — пустая сводка, а не падение', () {
    final withoutDigest = summaryJson()..remove('digest');
    final withoutCounts = summaryJson(
      digest: {'debtor_short_name': 'Иванов П. С.'},
    );

    expect(
      CaseSummaryResponse.fromJson(withoutDigest).toEntity().digest,
      CaseDigest.empty,
    );
    expect(
      CaseSummaryResponse.fromJson(withoutCounts).toEntity().digest,
      const CaseDigest(
        debtorShortName: 'Иванов П. С.',
        submissions: 0,
        counts: CaseCounts.zero,
      ),
    );
  });

  test('незнакомый deadline_kind ближайшего срока — unknown', () {
    final summary = CaseSummaryResponse.fromJson(
      summaryJson(
        digest: digestJson(
          nearestReply: {
            'submission_id': 'sub-3',
            'due_at': '2026-10-12',
            'deadline_kind': 'lunar_days',
            'deadline_total': 16,
            'elapsed': 5,
          },
        ),
      ),
    ).toEntity();

    expect(
      summary.digest.nearestReply?.deadlineKind,
      TrackDeadlineKind.unknown,
    );
  });
}
