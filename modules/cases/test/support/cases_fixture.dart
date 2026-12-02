import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';

/// Карточка дела для тестов: [kind] — серверный повод, без него — `null`.
/// [digest] — сводка; по умолчанию пустая, как у черновика.
CaseSummary summary(
  String id, {
  NextActionKind? kind,
  String? activeTurnId,
  CaseStatus status = CaseStatus.active,
  PlanStatus planStatus = PlanStatus.actual,
  DateTime? updatedAt,
  NextAction? action,
  CaseDigest digest = CaseDigest.empty,
  String? customTitle,
  DateTime? archivedAt,
}) => CaseSummary(
  id: id,
  title: 'Дело $id',
  customTitle: customTitle,
  status: status,
  archivedAt: archivedAt,
  planStatus: planStatus,
  activeTurnId: activeTurnId,
  nextAction: action ?? (kind == null ? null : NextAction(kind: kind)),
  digest: digest,
  createdAt: DateTime.utc(2026, 9),
  updatedAt: updatedAt ?? DateTime.utc(2026, 10),
);

/// Сводка дела: имя должника, счётчики и ближайший срок ответа.
CaseDigest digest({
  String? debtor = 'Иванов П. А.',
  int submissions = 0,
  int? planVersion,
  int documents = 0,
  int appeals = 0,
  int missingData = 0,
  int readyToSubmit = 0,
  int awaitingReply = 0,
  NearestReply? nearestReply,
  DateTime? factsUpdatedAt,
}) => CaseDigest(
  debtorShortName: debtor,
  submissions: submissions,
  planVersion: planVersion,
  documents: documents,
  counts: CaseCounts(
    appeals: appeals,
    missingData: missingData,
    readyToSubmit: readyToSubmit,
    awaitingReply: awaitingReply,
  ),
  nearestReply: nearestReply,
  factsUpdatedAt: factsUpdatedAt,
);

/// Ближайший срок ответа: [elapsed] из 16 рабочих дней.
NearestReply nearestReply(DateTime dueAt, {int elapsed = 5}) => NearestReply(
  submissionId: 'sub-wait',
  dueAt: dueAt,
  deadlineKind: TrackDeadlineKind.workingDays,
  deadlineTotal: 16,
  elapsed: elapsed,
);

/// Повод «выход»: отказ, определение или отписка.
NextAction appeal({
  ExitReason reason = ExitReason.refusal,
  DateTime? dueAt,
  DateTime? responseAt,
  bool inPlan = true,
  TrackDeadlineKind? deadlineKind,
  int? deadlineTotal,
  int? elapsed,
}) => NextAction(
  kind: NextActionKind.appealRunning,
  turnId: 'turn-1',
  submissionId: 'sub-1',
  exitReason: reason,
  responseAt: responseAt,
  templateId: 'complaint_osp_head',
  inPlan: inPlan,
  dueAt: dueAt,
  deadlineKind: deadlineKind,
  deadlineTotal: deadlineTotal,
  elapsed: elapsed,
);

/// Дело целиком для S3.
Case caseEntity({
  String id = 'case-1',
  PlanStatus planStatus = PlanStatus.actual,
  NextAction? nextAction,
  LastTurn? lastTurn,
  Facts facts = const Facts(),
  RawFacts rawFacts = RawFacts.empty,
}) => Case(
  id: id,
  title: 'Пристав бездействует',
  status: CaseStatus.active,
  planStatus: planStatus,
  createdAt: DateTime.utc(2026, 9),
  updatedAt: DateTime.utc(2026, 10),
  facts: facts,
  rawFacts: rawFacts,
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
