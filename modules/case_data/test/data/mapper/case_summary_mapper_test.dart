import 'package:case_data/data/dto/case_summary_response.dart';
import 'package:case_data/data/mapper/case_summary_mapper.dart';
import 'package:case_data/domain/entities/case_status.dart';
import 'package:case_data/domain/entities/next_action.dart';
import 'package:case_data/domain/entities/next_action_kind.dart';
import 'package:case_data/domain/entities/plan_status.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Map<String, dynamic> summaryJson({Object? nextAction}) => {
    'id': 'case-1',
    'title': 'Алименты на Петра',
    'status': 'active',
    'plan_status': 'actual',
    'active_turn_id': null,
    'next_action': nextAction,
    'created_at': '2026-10-01T09:00:00Z',
    'updated_at': '2026-10-02T09:00:00Z',
  };

  Map<String, dynamic> actionJson(String kind) => {
    'kind': kind,
    'turn_id': null,
    'submission_id': null,
    'template_id': null,
    'in_plan': null,
    'due_at': null,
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
}
