import 'package:case_data/data/dto/case_summary_response.dart';
import 'package:case_data/data/dto/next_action_response.dart';
import 'package:case_data/domain/entities/case_summary.dart';
import 'package:case_data/domain/entities/next_action.dart';

/// `CaseSummaryResponse` → [CaseSummary].
extension CaseSummaryMapper on CaseSummaryResponse {
  CaseSummary toEntity() => CaseSummary(
    id: id,
    title: title,
    status: status,
    planStatus: planStatus,
    activeTurnId: activeTurnId,
    nextAction: nextAction?.toEntity(),
    createdAt: createdAt,
    updatedAt: updatedAt,
  );
}

/// `NextActionResponse` → [NextAction]. Незнакомый `kind` доезжает
/// как `unknown`: повод пропускает тот, кто выбирает «Сейчас».
extension NextActionMapper on NextActionResponse {
  NextAction toEntity() => NextAction(
    kind: kind,
    turnId: turnId,
    submissionId: submissionId,
    templateId: templateId,
    inPlan: inPlan,
    dueAt: dueAt,
    documents: documents,
  );
}
