import 'package:case_data/data/dto/case_response.dart';
import 'package:case_data/data/mapper/case_mapper.dart';
import 'package:case_data/domain/entities/last_turn.dart';
import 'package:case_data/domain/entities/next_action_kind.dart';
import 'package:case_data/domain/entities/raw_facts.dart';
import 'package:case_data/domain/entities/submission_track.dart';
import 'package:case_data/domain/entities/turn_status.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _caseJson({List<Map<String, dynamic>>? tracks}) => {
  'id': '0aa00023-0000-4000-8000-000000000001',
  'title': 'Дело о взыскании алиментов',
  'status': 'active',
  'plan_status': 'actual',
  'created_at': '2026-01-01T00:00:00Z',
  'updated_at': '2026-01-02T00:00:00Z',
  'facts': {
    'schema_version': 1,
    'submissions': [
      {
        'id': 'sub-1',
        'template_id': 'req_ip_status_info',
        'submitted_at': '2026-09-01',
        'channel': 'in_person',
        'delivered_at': '2026-09-01',
      },
    ],
  },
  'submission_tracks': ?tracks,
};

void main() {
  group('CaseMapper — rawFacts (D74)', () {
    test('ветки вне Facts ядра остаются в rawFacts', () {
      final json = _caseJson();
      (json['facts'] as Map<String, dynamic>)['blocks'] = {
        'search': {'reason': null},
      };

      final kase = CaseResponse.fromJson(json).toEntity();

      expect(
        kase.rawFacts.at('blocks.search.reason'),
        isA<FactPresent>().having((fact) => fact.value, 'value', isNull),
      );
      expect(kase.rawFacts.at('blocks.penalty'), isA<FactAbsent>());
      expect(
        kase.rawFacts.at('submissions'),
        isA<FactPresent>().having(
          (fact) => fact.value,
          'value',
          isA<List<Object?>>(),
        ),
      );
    });
  });

  group('CaseMapper — submission_tracks (D63)', () {
    test('трек переносится целиком', () {
      final entity = CaseResponse.fromJson(
        _caseJson(
          tracks: [
            {
              'submission_id': 'sub-1',
              'state': 'appeal',
              'deadline_kind': 'working_days',
              'deadline_from': 'refusal',
              'deadline_total': 10,
              'elapsed': 3,
              'due_at': '2026-10-16',
              'exit_template_id': 'complaint_osp_head',
              'exit_in_plan': true,
            },
          ],
        ),
      ).toEntity();

      expect(entity.submissionTracks, [
        SubmissionTrack(
          submissionId: 'sub-1',
          state: SubmissionTrackState.appeal,
          deadlineKind: TrackDeadlineKind.workingDays,
          deadlineFrom: TrackDeadlineFrom.refusal,
          deadlineTotal: 10,
          elapsed: 3,
          dueAt: DateTime(2026, 10, 16),
          exitTemplateId: 'complaint_osp_head',
          exitInPlan: true,
        ),
      ]);
      expect(entity.trackOf('sub-1'), entity.submissionTracks.single);
      expect(entity.trackOf('sub-2'), isNull);
      expect(entity.trackOf(null), isNull);
    });

    test('незнакомые значения — unknown, null-поля — null', () {
      final track = CaseResponse.fromJson(
        _caseJson(
          tracks: [
            {
              'submission_id': 'sub-1',
              'state': 'extended',
              'deadline_kind': 'hours',
              'deadline_from': 'appeal',
              'deadline_total': null,
              'elapsed': null,
              'due_at': null,
              'exit_template_id': null,
              'exit_in_plan': false,
            },
          ],
        ),
      ).toEntity().submissionTracks.single;

      expect(track.state, SubmissionTrackState.unknown);
      expect(track.deadlineKind, TrackDeadlineKind.unknown);
      expect(track.deadlineFrom, TrackDeadlineFrom.unknown);
      expect(track.dueAt, isNull);
      expect(track.exitTemplateId, isNull);
    });

    test('нет поля submission_tracks — пусто', () {
      final entity = CaseResponse.fromJson(_caseJson()).toEntity();

      expect(entity.submissionTracks, isEmpty);
      expect(entity.facts.submissions.single.id, 'sub-1');
    });
  });

  group('CaseMapper — active_turn_id и next_action (D68)', () {
    test('без полей — null', () {
      final entity = CaseResponse.fromJson(_caseJson()).toEntity();

      expect(entity.activeTurnId, isNull);
      expect(entity.nextAction, isNull);
      expect(entity.lastTurn, isNull);
    });

    test('last_turn — ход и итог, незнакомый итог — unknown', () {
      final stop = CaseResponse.fromJson({
        ..._caseJson(),
        'last_turn': {'turn_id': 'turn-stop', 'status': 'stop'},
      }).toEntity();
      final future = CaseResponse.fromJson({
        ..._caseJson(),
        'last_turn': {'turn_id': 'turn-x', 'status': 'paused'},
      }).toEntity();

      expect(
        stop.lastTurn,
        const LastTurn(turnId: 'turn-stop', status: TurnStatus.stop),
      );
      expect(future.lastTurn?.status, TurnStatus.unknown);
    });

    test('stop без плана — ход стопа', () {
      final entity = CaseResponse.fromJson({
        ..._caseJson(),
        'active_turn_id': 'turn-2',
        'next_action': {
          'kind': 'stop',
          'turn_id': 'turn-1',
          'submission_id': null,
          'template_id': null,
          'in_plan': null,
          'due_at': null,
          'documents': null,
        },
      }).toEntity();

      expect(entity.activeTurnId, 'turn-2');
      expect(entity.nextAction?.kind, NextActionKind.stop);
      expect(entity.nextAction?.turnId, 'turn-1');
    });
  });
}
