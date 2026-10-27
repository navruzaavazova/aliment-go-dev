import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:cases/domain/entities/case_hub_data.dart';
import 'package:cases/domain/entities/case_state.dart';
import 'package:reference/reference.dart';

/// Факты S3 с заполненными сторонами, производством и долгом.
final hubFacts = Facts(
  creditor: const Creditor(fullName: 'Иванова Анна Петровна'),
  debtor: Debtor(
    fullName: 'Иванов Павел Андреевич',
    birthDate: DateTime(1986, 3, 14),
  ),
  enforcement: const Enforcement(
    status: EnforcementStatus.active,
    number: '12345/26/77001-ИП',
    region: '77',
    osp: Osp(name: 'Тверской ОСП'),
  ),
  debt: Debt(amount: 320000, calcDate: DateTime(2026, 9)),
  situation: const Situation(text: 'Пристав бездействует'),
);

/// Данные S3 по [kind]; план — у `plan` и `stale`.
CaseHubData hubData({
  CaseHubKind kind = CaseHubKind.plan,
  Facts? facts,
  bool canFillIntake = false,
  String? stopTurnId,
  String? activeTurnId,
  DateTime? archivedAt,
}) {
  final hasPlan = kind == CaseHubKind.plan || kind == CaseHubKind.stale;

  return CaseHubData(
    caseId: 'case-1',
    title: 'Пристав бездействует',
    kind: kind,
    facts: facts ?? hubFacts,
    updatedAt: DateTime(2026, 9, 18),
    catalog: Catalog(version: '1', items: const []),
    state: kind == CaseHubKind.draft
        ? const CaseState(
            kind: CaseStateKind.draft,
            draftVariant: DraftVariant.elsewhere,
          )
        : const CaseState(),
    plan: hasPlan
        ? PlanDigest(
            turnId: 'turn-1',
            summary: 'Подаём базовый комплекс ходатайств.',
            stepCount: 10,
            documentCount: 14,
            nearestDeadline: DateTime(2026, 10, 12),
            version: 2,
            createdAt: DateTime(2026, 9, 18),
          )
        : null,
    documents: hasPlan ? const DocumentCounts(ready: 6, missing: 3) : null,
    stopTurnId: stopTurnId,
    activeTurnId: activeTurnId,
    canFillIntake: canFillIntake,
    summary: CaseSummary(
      id: 'case-1',
      title: 'Пристав бездействует',
      status: archivedAt == null ? CaseStatus.active : CaseStatus.archived,
      archivedAt: archivedAt,
      planStatus: PlanStatus.actual,
      activeTurnId: activeTurnId,
      digest: const CaseDigest(
        debtorShortName: 'Иванов П. А.',
        submissions: 5,
        planVersion: 2,
        documents: 14,
        counts: CaseCounts.zero,
      ),
      createdAt: DateTime(2026, 9),
      updatedAt: DateTime(2026, 9, 18),
    ),
  );
}
