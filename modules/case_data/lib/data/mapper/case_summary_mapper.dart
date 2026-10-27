import 'package:case_data/data/dto/case_digest_response.dart';
import 'package:case_data/data/dto/case_summary_response.dart';
import 'package:case_data/data/dto/nearest_reply_response.dart';
import 'package:case_data/data/dto/next_action_response.dart';
import 'package:case_data/domain/entities/case_digest.dart';
import 'package:case_data/domain/entities/case_summary.dart';
import 'package:case_data/domain/entities/nearest_reply.dart';
import 'package:case_data/domain/entities/next_action.dart';

/// `CaseSummaryResponse` → [CaseSummary].
extension CaseSummaryMapper on CaseSummaryResponse {
  CaseSummary toEntity() => CaseSummary(
    id: id,
    title: title,
    customTitle: customTitle,
    status: status,
    archivedAt: archivedAt,
    planStatus: planStatus,
    activeTurnId: activeTurnId,
    nextAction: nextAction?.toEntity(),
    digest: digest?.toEntity() ?? CaseDigest.empty,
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
    exitReason: exitReason,
    responseAt: responseAt,
    templateId: templateId,
    inPlan: inPlan,
    dueAt: dueAt,
    deadlineKind: deadlineKind,
    deadlineTotal: deadlineTotal,
    elapsed: elapsed,
    documents: documents,
  );
}

/// `CaseDigestResponse` → [CaseDigest]. Без `counts` — нули.
extension CaseDigestMapper on CaseDigestResponse {
  CaseDigest toEntity() => CaseDigest(
    debtorShortName: debtorShortName,
    submissions: submissions,
    planVersion: planVersion,
    documents: documents,
    counts: counts?.toEntity() ?? CaseCounts.zero,
    nearestReply: nearestReply?.toEntity(),
    factsUpdatedAt: factsUpdatedAt,
  );
}

extension CaseCountsMapper on CaseCountsResponse {
  CaseCounts toEntity() => CaseCounts(
    appeals: appeals,
    missingData: missingData,
    readyToSubmit: readyToSubmit,
    awaitingReply: awaitingReply,
  );
}

extension NearestReplyMapper on NearestReplyResponse {
  NearestReply toEntity() => NearestReply(
    submissionId: submissionId,
    dueAt: dueAt,
    deadlineKind: deadlineKind,
    deadlineTotal: deadlineTotal,
    elapsed: elapsed,
  );
}
