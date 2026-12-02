import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:cases/domain/case_hub_builder.dart';
import 'package:cases/domain/entities/case_hub_data.dart';
import 'package:cases/domain/entities/case_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:reference/reference.dart';

import '../support/cases_fixture.dart';
import '../support/hub_fixture.dart';

class _MockResolver extends Mock implements DeadlineResolver {}

void main() {
  late _MockResolver resolver;
  final today = DateTime(2026, 10, 20);

  final catalog = Catalog(
    version: '1',
    items: const [
      CatalogItem(id: 'req_a', title: 'А', hasTemplate: true),
      CatalogItem(id: 'req_b', title: 'Б', hasTemplate: true),
      CatalogItem(id: 'req_c', title: 'В', hasTemplate: true),
      CatalogItem(
        id: 'req_wait',
        title: 'Шаблон готовится',
        hasTemplate: false,
      ),
    ],
  );

  const deadline = {'kind': 'working_days', 'value': 16, 'from': 'delivery'};

  setUpAll(() {
    registerFallbackValue(
      const Deadline(
        kind: DeadlineKind.workingDays,
        value: 1,
        from: DeadlineFrom.delivery,
      ),
    );
    registerFallbackValue(const Facts());
    registerFallbackValue(const DeadlineAnchors());
  });

  setUp(() {
    resolver = _MockResolver();
    when(() => resolver.resolve(any(), any())).thenReturn(null);
  });

  CaseHubData build({Case? entity, Plan? value, LocalIntakeDraft? draft}) =>
      CaseHubBuilder.build(
        caseEntity: entity ?? caseEntity(),
        plan: value,
        catalog: catalog,
        draft: draft,
        resolver: resolver,
        today: today,
      );

  group('состояние', () {
    test('план есть — plan', () {
      expect(build(value: plan()).kind, CaseHubKind.plan);
    });

    test('плана нет — draft, без счётчиков', () {
      final data = build();

      expect(data.kind, CaseHubKind.draft);
      expect(data.plan, isNull);
      expect(data.documents, isNull);
    });

    test('plan.stale — stale', () {
      expect(build(value: plan(stale: true)).kind, CaseHubKind.stale);
    });

    test('дело plan_status stale при свежем плане — stale', () {
      expect(
        build(
          entity: caseEntity(planStatus: PlanStatus.stale),
          value: plan(),
        ).kind,
        CaseHubKind.stale,
      );
    });

    test('stop по next_action — stop с ходом', () {
      final data = build(
        entity: caseEntity(
          nextAction: const NextAction(
            kind: NextActionKind.stop,
            turnId: 'turn-stop',
          ),
        ),
      );

      expect(data.kind, CaseHubKind.stop);
      expect(data.stopTurnId, 'turn-stop');
    });

    test('stop за жалобой — по last_turn, не по next_action', () {
      final data = build(
        entity: caseEntity(
          nextAction: const NextAction(
            kind: NextActionKind.responseOverdue,
            templateId: 'complaint_osp_head',
          ),
          lastTurn: const LastTurn(
            turnId: 'turn-stop',
            status: TurnStatus.stop,
          ),
        ),
      );

      expect(data.kind, CaseHubKind.stop);
      expect(data.stopTurnId, 'turn-stop');
    });

    test('last_turn не stop — next_action stop не считается', () {
      final data = build(
        entity: caseEntity(
          nextAction: const NextAction(
            kind: NextActionKind.stop,
            turnId: 'old-stop',
          ),
          lastTurn: const LastTurn(
            turnId: 'turn-ready',
            status: TurnStatus.ready,
          ),
        ),
        value: plan(),
      );

      expect(data.kind, CaseHubKind.plan);
      expect(data.stopTurnId, isNull);
    });

    test('stop без хода — как черновик', () {
      final data = build(
        entity: caseEntity(
          nextAction: const NextAction(kind: NextActionKind.stop),
        ),
      );

      expect(data.kind, CaseHubKind.draft);
    });
  });

  test('счётчики: «шаблон готовится» и неизвестные каталогу не считаются', () {
    final data = build(
      value: plan(
        documents: ['req_a', 'req_b', 'req_c', 'req_wait', 'req_unknown'],
        missingFields: {
          'req_b': ['enforcement.number'],
          'req_wait': ['debtor.full_name'],
          'req_c': [],
        },
      ),
    );

    expect(data.documents, const DocumentCounts(ready: 2, missing: 1));
    expect(data.plan?.documentCount, 4);
  });

  test('ходатайство на прошедший срок (overdue_documents) не в счёт (D83)', () {
    final data = build(
      value: plan(
        steps: [
          {
            ...step(1, documents: ['req_a'], deadline: deadline),
            'overdue_documents': ['req_b'],
          },
        ],
        documents: ['req_a', 'req_b'],
        missingFields: {
          'req_b': ['enforcement.number'],
        },
      ),
    );

    // Срок не посчитан (даты ответа нет) — как «в срок» на S8.
    expect(data.documents, const DocumentCounts(ready: 1, missing: 0));
    expect(data.plan?.documentCount, 1);
  });

  test('ходатайство при прошедшем сроке — в счёте, как на S8 (D83, D89)', () {
    when(() => resolver.resolve(any(), any(), anchors: any(named: 'anchors')))
        .thenReturn(DateTime(2026, 10, 9));

    final data = build(
      value: plan(
        steps: [
          {
            ...step(1, documents: ['req_a'], deadline: deadline),
            'overdue_documents': ['req_b'],
          },
        ],
        documents: ['req_a', 'req_b'],
        missingFields: {
          'req_b': ['enforcement.number'],
        },
      ),
    );

    expect(data.documents, const DocumentCounts(ready: 1, missing: 1));
    expect(data.plan?.documentCount, 2);
  });

  test('даты из ответов спецблоков — из сырых фактов дела (D89)', () {
    build(
      entity: caseEntity(
        rawFacts: const RawFacts({
          'blocks': {
            'arrest_sale': {
              'arrest_imposed': {'status': 'yes', 'date': '2026-10-15'},
            },
          },
        }),
      ),
      value: plan(steps: [step(1, deadline: deadline)]),
    );

    verify(
      () => resolver.resolve(
        any(),
        any(),
        anchors: DeadlineAnchors(arrestImposed: DateTime(2026, 10, 15)),
      ),
    ).called(1);
  });

  test('сводка плана: шаги, версия, ход', () {
    final data = build(value: plan(steps: [step(1), step(2)]));

    expect(data.plan?.stepCount, 2);
    expect(data.plan?.version, 2);
    expect(data.plan?.turnId, 'turn-1');
    expect(data.plan?.createdAt, DateTime.parse('2026-09-18T10:00:00Z'));
  });

  test('ближайший срок — минимальный не раньше сегодня', () {
    var call = 0;
    final dates = [
      DateTime(2026, 10, 19),
      DateTime(2026, 11, 2),
      DateTime(2026, 10, 25),
    ];
    when(() => resolver.resolve(any(), any())).thenAnswer((_) => dates[call++]);

    final data = build(
      value: plan(
        steps: [
          step(1, deadline: deadline),
          step(2, deadline: deadline),
          step(3, deadline: deadline),
          step(4),
        ],
      ),
    );

    expect(data.plan?.nearestDeadline, DateTime(2026, 10, 25));
  });

  test('пилюля сводки — тем же резолвером, что карточка S2 (П-2)', () {
    expect(build(value: plan(stale: true)).state.kind, isNull);
    expect(
      build(
        entity: caseEntity(planStatus: PlanStatus.stale),
        value: plan(),
      ).state.kind,
      CaseStateKind.planStale,
    );
    expect(
      build(draft: const LocalIntakeDraft(finished: false, caseId: 'case-1'))
          .state
          .kind,
      CaseStateKind.draft,
    );
    expect(
      build(
        entity: caseEntity(
          nextAction: const NextAction(kind: NextActionKind.stop),
        ),
      ).state.kind,
      CaseStateKind.stop,
    );
  });

  test('идущий ход дела — в данных S3', () {
    final data = build(
      entity: Case(
        id: 'case-1',
        title: 'Дело',
        status: CaseStatus.active,
        planStatus: PlanStatus.none,
        createdAt: DateTime.utc(2026, 9),
        updatedAt: DateTime.utc(2026, 10),
        facts: const Facts(),
        activeTurnId: 'turn-busy',
      ),
    );

    expect(data.activeTurnId, 'turn-busy');
    expect(data.isProcessing, isTrue);
  });

  test('«Заполнить» — только у дела из незаконченной анкеты', () {
    expect(
      build(draft: const LocalIntakeDraft(finished: false, caseId: 'case-1'))
          .canFillIntake,
      isTrue,
    );
    expect(
      build(draft: const LocalIntakeDraft(finished: false, caseId: 'other'))
          .canFillIntake,
      isFalse,
    );
    expect(
      build(draft: const LocalIntakeDraft(finished: true, caseId: 'case-1'))
          .canFillIntake,
      isFalse,
    );
    expect(build().canFillIntake, isFalse);
  });

  group('завершённое дело — строки S3 (AG-0031)', () {
    test('документов плана: счётчики, без них — план, без плана — 0', () {
      expect(hubData().planDocumentCount, 9);
      expect(hubData(kind: CaseHubKind.draft).planDocumentCount, 0);
      expect(hubData().submissionCount, 0);
    });
  });
}
