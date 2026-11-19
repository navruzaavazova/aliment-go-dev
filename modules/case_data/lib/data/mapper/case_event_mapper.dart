import 'package:case_data/data/dto/case_event_response.dart';
import 'package:case_data/data/mapper/answer_value_mapper.dart';
import 'package:case_data/domain/entities/case_history_item.dart';
import 'package:case_data/domain/entities/clarification.dart';
import 'package:case_data/domain/entities/turn_digest.dart';

/// `CaseEventResponse` → [CaseHistoryItem]. Незнакомый `kind` и событие
/// без своего блока — `null`: S10 их пропускает (D15).
extension CaseEventMapper on CaseEventResponse {
  static const _caseCreated = 'case_created';
  static const _turn = 'turn';
  static const _planVersion = 'plan_version';
  static const _submission = 'submission';
  static const _response = 'response';
  static const _documentPrepared = 'document_prepared';

  CaseHistoryItem? toEntity() => switch (kind) {
    _caseCreated => HistoryCaseCreated(id: id, at: at),
    _turn => _turnEvent(),
    _planVersion => _planVersionEvent(),
    _submission => _submissionEvent(),
    _response => _responseEvent(),
    _documentPrepared => _documentPreparedEvent(),
    _ => null,
  };

  HistoryTurn? _turnEvent() {
    final turn = this.turn;
    if (turn == null) return null;

    return HistoryTurn(
      id: id,
      at: at,
      digest: turn.toEntity(),
      clarifications: List.unmodifiable(
        turn.clarifications.map(
          (clarification) => Clarification(
            questionId: clarification.questionId,
            answer: answerValueFromJson(clarification.answer),
            isAssumed: clarification.assumed,
          ),
        ),
      ),
    );
  }

  HistoryPlanVersion? _planVersionEvent() {
    final plan = planVersion;
    if (plan == null) return null;

    return HistoryPlanVersion(
      id: id,
      at: at,
      version: plan.version,
      turnId: plan.turnId,
      stepsCount: plan.stepsCount,
      documentsCount: plan.documentsCount,
      isCurrent: plan.isCurrent,
    );
  }

  HistorySubmission? _submissionEvent() {
    final submission = this.submission;
    if (submission == null) return null;

    return HistorySubmission(
      id: id,
      at: at,
      count: submission.count,
      channels: Set.unmodifiable({submission.channel}),
    );
  }

  HistoryResponse? _responseEvent() {
    final response = this.response;
    if (response == null) return null;

    return HistoryResponse(
      id: id,
      at: at,
      submissionId: response.submissionId,
      templateId: response.templateId,
      response: response.response,
      appealDueAt: response.appealDueAt,
    );
  }

  /// Без блока или с пустым списком — пропуск, как событие не по схеме.
  HistoryDocumentsPrepared? _documentPreparedEvent() {
    final templateIds = documentPrepared?.templateIds;
    if (templateIds == null || templateIds.isEmpty) return null;

    return HistoryDocumentsPrepared(
      id: id,
      at: at,
      templateIds: List.unmodifiable(templateIds),
    );
  }
}

/// `TurnDigestResponse` → [TurnDigest]: строка ленты и событие хода.
extension TurnDigestMapper on TurnDigestResponse {
  TurnDigest toEntity() => TurnDigest(
    turnId: turnId,
    caseId: caseId,
    index: index,
    status: status,
    failureCode: failure?.code,
    gist: gist,
    isFirst: first,
    clarificationsCount: clarificationsCount,
    planVersion: planVersion,
    isResumable: resumable,
    createdAt: createdAt,
  );
}
