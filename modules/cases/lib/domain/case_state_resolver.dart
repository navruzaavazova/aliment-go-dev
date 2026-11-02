import 'package:case_data/case_data.dart';
import 'package:cases/domain/entities/case_state.dart';

/// Одна функция приоритета (AG-0030 SPEC §1, D69): главное состояние дела
/// и его счётчики — для карточки S2, «Сейчас», порядка списка и пилюли S3.
///
/// Сервер отдаёт старший повод `next_action` и счётчики `digest`; здесь —
/// только то, что знает клиент:
/// - идёт ход (`active_turn_id`) — главное `analyzing`, если нет поводов
///   от подач (1–2); поводы от плана (3–6) и их счётчики отбрасываются, даже
///   если сервер их прислал (Д-93);
/// - ждём ответ — по `digest.counts.awaiting_reply`;
/// - черновик — по `status: draft` и анкете на этом устройстве;
/// - истёк ли срок жалобы — по `today`.
///
/// Незнакомый `kind` — повода нет (как в AG-0029), незнакомый `exit_reason`
/// — отказ. Логика здесь, а не в `alimony_core`: в ней участвует устройство.
abstract final class CaseStateResolver {
  /// Не больше двух счётчиков (SPEC §2).
  static const int maxCounters = 2;

  /// Карточка дела из списка: главное состояние и счётчики.
  static CaseState resolve(
    CaseSummary summary, {
    required LocalIntakeDraft? draft,
    required DateTime today,
  }) {
    final counts = summary.digest.counts;
    final main = _main(
      action: summary.nextAction,
      isAnalyzing: summary.activeTurnId != null,
      planStatus: summary.planStatus,
      isAwaiting: counts.awaitingReply > 0,
      isDraft:
          summary.status == CaseStatus.draft ||
          _hasUnfinished(draft, summary.id),
    );

    return _state(
      main,
      action: summary.nextAction,
      draft: draft,
      caseId: summary.id,
      today: today,
      counters: _counters(
        main,
        counts: counts,
        isStale: summary.planStatus == PlanStatus.stale,
        isAnalyzing: summary.activeTurnId != null,
      ),
    );
  }

  /// Дело целиком — пилюля сводки S3 (П-2): только главное состояние.
  /// Ждём ответ — по трекам подач.
  static CaseState ofCase(
    Case value, {
    required LocalIntakeDraft? draft,
    required DateTime today,
  }) {
    final isAwaiting = value.submissionTracks.any(
      (track) => switch (track.state) {
        SubmissionTrackState.waiting ||
        SubmissionTrackState.check ||
        SubmissionTrackState.inTransit => true,
        _ => false,
      },
    );
    final main = _main(
      action: value.nextAction,
      isAnalyzing: value.activeTurnId != null,
      planStatus: value.planStatus,
      isAwaiting: isAwaiting,
      isDraft:
          value.status == CaseStatus.draft || _hasUnfinished(draft, value.id),
    );

    return _state(
      main,
      action: value.nextAction,
      draft: draft,
      caseId: value.id,
      today: today,
      counters: const <CaseCounter>[],
    );
  }

  static bool _hasUnfinished(LocalIntakeDraft? draft, String caseId) =>
      draft != null && !draft.finished && draft.caseId == caseId;

  static CaseStateKind? _main({
    required NextAction? action,
    required bool isAnalyzing,
    required PlanStatus planStatus,
    required bool isAwaiting,
    required bool isDraft,
  }) {
    final byAction = switch (action?.kind) {
      NextActionKind.responseOverdue => CaseStateKind.overdue,
      NextActionKind.appealRunning => CaseStateKind.appeal,
      NextActionKind.stop => CaseStateKind.stop,
      NextActionKind.missingData => CaseStateKind.needsFields,
      NextActionKind.readyToSubmit => CaseStateKind.ready,
      NextActionKind.planStale => CaseStateKind.planStale,
      NextActionKind.unknown || null => null,
    };
    final fromSubmissions =
        byAction == CaseStateKind.overdue || byAction == CaseStateKind.appeal;

    if (fromSubmissions) return byAction;
    if (isAnalyzing) return CaseStateKind.analyzing;
    if (byAction != null) return byAction;
    // Сервер без повода, а план устарел — как в AG-0029.
    if (planStatus == PlanStatus.stale) return CaseStateKind.planStale;
    if (isAwaiting) return CaseStateKind.awaitingReply;
    if (isDraft) return CaseStateKind.draft;

    return null;
  }

  static CaseState _state(
    CaseStateKind? main, {
    required NextAction? action,
    required LocalIntakeDraft? draft,
    required String caseId,
    required DateTime today,
    required List<CaseCounter> counters,
  }) => switch (main) {
    CaseStateKind.appeal => CaseState(
      kind: main,
      appealExit: switch (action?.exitReason) {
        ExitReason.ruling => AppealExit.ruling,
        ExitReason.formalReply ||
        ExitReason.certificate ||
        ExitReason.notice => AppealExit.formalReply,
        ExitReason.refusal || ExitReason.unknown || null => AppealExit.refusal,
      },
      appealDeadline: switch (action?.dueAt) {
        null => AppealDeadline.none,
        final due when due.isBefore(today) => AppealDeadline.expired,
        _ => AppealDeadline.running,
      },
      counters: counters,
    ),
    CaseStateKind.draft => _draft(draft, caseId),
    _ => CaseState(kind: main, counters: counters),
  };

  static CaseState _draft(LocalIntakeDraft? draft, String caseId) {
    final isOwn = draft != null && draft.caseId == caseId;

    return CaseState(
      kind: CaseStateKind.draft,
      draftVariant: !isOwn
          ? DraftVariant.elsewhere
          : draft.finished
          ? DraftVariant.noPlan
          : DraftVariant.step,
      draftStep: isOwn && !draft.finished ? draft.progress : null,
    );
  }

  /// Остальные состояния того же дела по приоритету, не больше двух.
  /// `overdue` счётчиком не бывает — он всегда главный (Д-95); у `stop`,
  /// `draft`, `analyzing` и дела без состояния счётчиков нет; пока идёт
  /// ход, счётчиков от плана нет (Д-93).
  static List<CaseCounter> _counters(
    CaseStateKind? main, {
    required CaseCounts counts,
    required bool isStale,
    required bool isAnalyzing,
  }) {
    switch (main) {
      case null ||
          CaseStateKind.stop ||
          CaseStateKind.draft ||
          CaseStateKind.analyzing:
        return const <CaseCounter>[];
      case _:
        break;
    }

    final fromPlan = !isAnalyzing;

    return <CaseCounter>[
      if (main != CaseStateKind.appeal && counts.appeals > 0)
        CaseCounter(CaseCounterKind.appeals, counts.appeals),
      if (fromPlan &&
          main != CaseStateKind.needsFields &&
          counts.missingData > 0)
        CaseCounter(CaseCounterKind.missingData, counts.missingData),
      if (fromPlan && main != CaseStateKind.ready && counts.readyToSubmit > 0)
        CaseCounter(CaseCounterKind.ready, counts.readyToSubmit),
      if (fromPlan && main != CaseStateKind.planStale && isStale)
        const CaseCounter(CaseCounterKind.planStale),
      if (main != CaseStateKind.awaitingReply && counts.awaitingReply > 0)
        CaseCounter(CaseCounterKind.awaitingReply, counts.awaitingReply),
    ].take(maxCounters).toList();
  }
}
