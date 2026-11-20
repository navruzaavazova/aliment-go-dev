import 'package:alimony_core/alimony_core.dart';
import 'package:test/test.dart';

PlanStep _step(int n, List<String> documents) => PlanStep(
  n: n,
  kind: StepKind.document,
  phase: PlanPhase.now,
  title: 'Шаг $n',
  body: '…',
  documents: documents,
);

Plan _plan({
  List<PlanStep> steps = const [],
  List<String> documents = const [],
}) => Plan(
  id: 'plan-1',
  caseId: 'case-1',
  turnId: 'turn-1',
  version: 1,
  createdAt: DateTime.utc(2026, 11, 2),
  algorithm: PlanAlgorithm.base,
  summary: '…',
  steps: steps,
  documents: [
    for (final templateId in documents)
      PlanDocument(templateId: templateId, required: true),
  ],
);

void main() {
  group('PlanDocumentLookup.stepWithDocument', () {
    test('первый шаг с документом, а не последующие', () {
      final plan = _plan(
        steps: [
          _step(1, ['req_a']),
          _step(2, ['req_b', 'complaint_c']),
          _step(3, ['complaint_c']),
        ],
      );

      expect(plan.stepWithDocument('complaint_c')?.n, 2);
      expect(plan.stepWithDocument('req_a')?.n, 1);
    });

    test('документа нет ни в одном шаге — null', () {
      final plan = _plan(
        steps: [
          _step(1, ['req_a']),
        ],
        documents: ['req_b'],
      );

      expect(plan.stepWithDocument('req_b'), isNull);
      expect(_plan().stepWithDocument('req_a'), isNull);
    });
  });

  group('PlanDocumentLookup.hasDocument', () {
    test('по Plan.documents, а не по шагам', () {
      final plan = _plan(
        steps: [
          _step(1, ['req_a']),
        ],
        documents: ['req_b'],
      );

      expect(plan.hasDocument('req_b'), isTrue);
      expect(plan.hasDocument('req_a'), isFalse);
      expect(plan.hasDocument('unknown'), isFalse);
    });
  });
}
