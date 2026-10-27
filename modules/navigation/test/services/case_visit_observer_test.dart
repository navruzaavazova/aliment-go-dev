import 'dart:async';

import 'package:case_data/case_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigation/routes/app_router.dart';
import 'package:navigation/services/case_visit_observer.dart';
import 'package:navigation/services/created_case_visit_marker.dart';
import 'package:situation/situation.dart';

class _RecordingVisits implements CaseVisitService {
  final List<String> marked = <String>[];
  final List<String> cleared = <String>[];

  @override
  Future<void> markOpened(String caseId) async => marked.add(caseId);

  @override
  Future<Map<String, DateTime>> lastOpened() async => const {};

  @override
  Future<void> retainOnly(Set<String> caseIds) async {}

  @override
  Future<void> markTransferred(String caseId) async {}

  @override
  Future<Set<String>> transferred() async => const {};

  @override
  Future<void> clearTransferred(String caseId) async => cleared.add(caseId);

  @override
  Future<void> forget(String caseId) async {}
}

class _FakePendingCase implements PendingCaseService {
  // Закрывает тест.
  // ignore: close_sinks
  final StreamController<CaseRef> controller = StreamController<CaseRef>();

  @override
  Stream<CaseRef> get created => controller.stream;

  @override
  Future<PendingCaseResult> ensureCreated() async => const PendingCaseAbsent();

  @override
  Future<CaseRef?> current() async => null;
}

void main() {
  group('CaseVisitObserver.caseIdOf (D68)', () {
    test('S3, S8 и S9 — дело открыто', () {
      expect(
        CaseVisitObserver.caseIdOf(const CaseHubRouteArgs(caseId: 'a')),
        'a',
      );
      expect(
        CaseVisitObserver.caseIdOf(
          const PlanRouteArgs(caseId: 'b', turnId: 't'),
        ),
        'b',
      );
      expect(
        CaseVisitObserver.caseIdOf(
          const DocumentRouteArgs(caseId: 'c', templateId: 'req_a'),
        ),
        'c',
      );
    });

    test('другие роуты и роуты без аргументов — не отметка', () {
      expect(
        CaseVisitObserver.caseIdOf(
          const TurnRouteArgs(caseId: 'a', turnId: 't'),
        ),
        isNull,
      );
      expect(
        CaseVisitObserver.caseIdOf(
          const SituationRouteArgs(args: SituationArgs.pending()),
        ),
        isNull,
      );
      expect(CaseVisitObserver.caseIdOf(null), isNull);
    });

    test('не-auto_route роут — не отметка', () {
      final visits = _RecordingVisits();
      CaseVisitObserver(visits: visits).didPush(
        MaterialPageRoute<void>(builder: (_) => const SizedBox()),
        null,
      );

      expect(visits.marked, isEmpty);
      expect(visits.cleared, isEmpty);
    });

    test('дело открыто — отметка и снятие гостевой пометки (D69)', () {
      final visits = _RecordingVisits();

      CaseVisitObserver(visits: visits).opened('a');

      expect(visits.marked, ['a']);
      expect(visits.cleared, ['a']);
    });
  });

  test(
    'CreatedCaseVisitMarker — дело из анкеты — последнее открытое',
    () async {
      final pending = _FakePendingCase();
      final visits = _RecordingVisits();
      final marker = CreatedCaseVisitMarker(
        pendingCase: pending,
        visits: visits,
      )..attach();

      pending.controller.add(const CaseRef(id: 'guest', title: 'Дело'));
      await pumpEventQueue();
      await marker.detach();
      pending.controller.add(const CaseRef(id: 'after', title: 'Дело'));
      await pumpEventQueue();

      expect(visits.marked, ['guest']);
    },
  );
}
