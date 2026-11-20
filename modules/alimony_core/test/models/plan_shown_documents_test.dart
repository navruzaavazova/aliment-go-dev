import 'package:alimony_core/alimony_core.dart';
import 'package:test/test.dart';

PlanStep _step(
  int n, {
  List<String> documents = const [],
  List<String> overdue = const [],
  List<String> alternative = const [],
}) => PlanStep(
  n: n,
  kind: StepKind.document,
  phase: PlanPhase.now,
  title: 'Шаг $n',
  body: '…',
  documents: documents,
  overdueDocuments: overdue,
  alternatives: [
    if (alternative.isNotEmpty)
      StepAlternative(title: 'Или', body: '…', documents: alternative),
  ],
);

Plan _plan(List<PlanStep> steps, List<String> documents) => Plan(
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

List<String> _ids(List<PlanDocument> documents) => [
  for (final document in documents) document.templateId,
];

void main() {
  group('PlanShownDocuments.shownDocuments', () {
    final plan = _plan(
      [
        _step(1, documents: ['complaint_a']),
        _step(2, documents: ['claim_b'], overdue: ['pet_restore']),
      ],
      ['complaint_a', 'claim_b', 'pet_restore', 'notice_free'],
    );

    test('без предиката (S3, даты нет) — overdue_documents не в счёт', () {
      expect(_ids(plan.shownDocuments()), [
        'complaint_a',
        'claim_b',
        'notice_free',
      ]);
    });

    test('срок шага не прошёл — ходатайства нет', () {
      expect(_ids(plan.shownDocuments(isOverdueShown: (_) => false)), [
        'complaint_a',
        'claim_b',
        'notice_free',
      ]);
    });

    test('срок прошёл — ходатайство в счёт', () {
      expect(
        _ids(plan.shownDocuments(isOverdueShown: (step) => step.n == 2)),
        ['complaint_a', 'claim_b', 'pet_restore', 'notice_free'],
      );
    });

    test('документ есть и в шаге или в «или» другого шага — остаётся', () {
      final shared = _plan(
        [
          _step(1, documents: ['claim_b'], overdue: ['pet_restore']),
          _step(2, alternative: ['pet_restore']),
          _step(3, documents: ['req_c'], overdue: ['req_c']),
        ],
        ['claim_b', 'pet_restore', 'req_c'],
      );

      expect(_ids(shared.shownDocuments()), ['claim_b', 'pet_restore', 'req_c']);
    });
  });
}
