import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';

/// Карточка дела для тестов: [kind] — серверный повод, без него — `null`.
CaseSummary summary(
  String id, {
  NextActionKind? kind,
  String? activeTurnId,
  CaseStatus status = CaseStatus.active,
  PlanStatus planStatus = PlanStatus.actual,
  DateTime? updatedAt,
  NextAction? action,
}) => CaseSummary(
  id: id,
  title: 'Дело $id',
  status: status,
  planStatus: planStatus,
  activeTurnId: activeTurnId,
  nextAction: action ?? (kind == null ? null : NextAction(kind: kind)),
  createdAt: DateTime.utc(2026, 9),
  updatedAt: updatedAt ?? DateTime.utc(2026, 10),
);

/// Дело целиком для S3.
Case caseEntity({
  String id = 'case-1',
  PlanStatus planStatus = PlanStatus.actual,
  NextAction? nextAction,
  LastTurn? lastTurn,
  Facts facts = const Facts(),
}) => Case(
  id: id,
  title: 'Пристав бездействует',
  status: CaseStatus.active,
  planStatus: planStatus,
  createdAt: DateTime.utc(2026, 9),
  updatedAt: DateTime.utc(2026, 10),
  facts: facts,
  nextAction: nextAction,
  lastTurn: lastTurn,
);

/// План из JSON контракта: документы и шаги — по аргументам.
Plan plan({
  bool stale = false,
  List<Map<String, Object?>> steps = const [],
  List<String> documents = const [],
  Map<String, List<String>> missingFields = const {},
}) => Plan.fromJson({
  'id': 'plan-1',
  'case_id': 'case-1',
  'turn_id': 'turn-1',
  'version': 2,
  'stale': stale,
  'created_at': '2026-09-18T10:00:00Z',
  'missing_fields': missingFields,
  'algorithm': 'base',
  'summary': 'Пристав бездействует.',
  'assumptions': <String>[],
  'warnings': <Object>[],
  'steps': steps,
  'documents': [
    for (final id in documents) {'template_id': id, 'required': true},
  ],
});

/// Шаг плана в JSON контракта.
Map<String, Object?> step(
  int n, {
  List<String> documents = const [],
  Map<String, Object?>? deadline,
  String kind = 'submit',
}) => {
  'n': n,
  'kind': kind,
  'phase': 'now',
  'title': 'Шаг $n',
  'body': '…',
  'documents': documents,
  'condition': null,
  'deadline': deadline,
};
