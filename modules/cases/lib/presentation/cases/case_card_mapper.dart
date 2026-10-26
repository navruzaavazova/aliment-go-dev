import 'dart:ui';

import 'package:case_data/case_data.dart';
import 'package:cases/domain/entities/case_list_item.dart';
import 'package:cases/domain/entities/case_state.dart';
import 'package:cases/presentation/cases/case_card_view.dart';
import 'package:common_base/localization.dart';

/// [CaseListItem] → [CaseCardView] по главному состоянию дела (D69).
///
/// Подпись — «{должник} · главная строка»; имени нет — только строка.
/// Полная карточка (одно дело) у «ждём ответ» и выхода с идущим сроком —
/// прогресс, мета и «{должник} · N подач» (Д-94); у остальных и у «все
/// в пути» — как компактная. Главная строка без должника — она же подпись
/// шита «Ещё N дел» (П-5).
class CaseCardMapper {
  const CaseCardMapper(this._locale, this._dateLocale);

  final AppLocalizations _locale;
  final Locale _dateLocale;

  CaseCardView map(CaseListItem item, {required bool isFull}) {
    final summary = item.summary;
    final state = item.state;
    final digest = summary?.digest;
    final line = mainLine(summary, state);
    final deadline = isFull ? _deadline(summary, state) : null;

    return CaseCardView(
      title: summary?.title ?? _locale.casesDraftTitle,
      eyebrow: item.isTransferred ? _locale.casesGuestMark : null,
      subtitle: _withDebtor(
        digest?.debtorShortName,
        deadline == null
            ? line
            : _locale.casesLineSubmissions(digest?.submissions ?? 0),
      ),
      counters: [for (final counter in state.counters) _counter(counter)],
      progress: deadline?.progress,
      metaStart: deadline?.elapsed,
      metaEnd: deadline?.due,
      hasError: state.kind == CaseStateKind.overdue,
    );
  }

  /// Главная строка состояния без должника; `null` — состояния нет.
  String? mainLine(CaseSummary? summary, CaseState state) {
    final action = summary?.nextAction;
    final digest = summary?.digest;
    final counts = digest?.counts ?? CaseCounts.zero;
    final documents = action?.documents;

    return switch (state.kind) {
      null => null,
      CaseStateKind.overdue => switch (action?.dueAt) {
        final overdueAt? => _locale.casesLineOverdue(_date(overdueAt)),
        null => _locale.casesLineOverdueNoDate,
      },
      CaseStateKind.appeal => _appealLine(action, state),
      CaseStateKind.stop => _locale.casesLineStop,
      CaseStateKind.needsFields => switch (documents ?? counts.missingData) {
        final count when count > 0 => _locale.casesLineMissing(count),
        _ => _locale.casesLineMissingNoCount,
      },
      CaseStateKind.ready => switch (documents ?? counts.readyToSubmit) {
        final count when count > 0 => _locale.casesLineReady(count),
        _ => _locale.casesLineReadyNoCount,
      },
      CaseStateKind.planStale => switch (summary) {
        final value? => _locale.casesLineStale(_date(factsChangedAt(value))),
        null => null,
      },
      CaseStateKind.analyzing => _locale.casesLineAnalyzing,
      CaseStateKind.awaitingReply => switch (digest?.nearestReply?.dueAt) {
        final replyAt? => _locale.casesLineAwaiting(_date(replyAt)),
        null => _locale.casesLineInTransit(counts.awaitingReply),
      },
      CaseStateKind.draft => switch (state.draftVariant) {
        DraftVariant.step => _locale.casesLineDraftStep(
          state.draftStep ?? 1,
          LocalIntakeDraft.stepCount,
        ),
        DraftVariant.noPlan => _locale.casesLineDraftNoPlan,
        DraftVariant.elsewhere || null => _locale.casesLineDraftElsewhere,
      },
    };
  }

  /// Когда изменились факты — «факты изменились D»; сервер без даты —
  /// последнее изменение дела.
  static DateTime factsChangedAt(CaseSummary summary) =>
      (summary.digest.factsUpdatedAt ?? summary.updatedAt).toLocal();

  String _appealLine(NextAction? action, CaseState state) {
    final due = action?.dueAt;
    final date = due == null ? null : _date(due);

    return switch ((state.appealDeadline, state.appealExit, date)) {
      (AppealDeadline.expired, _, final text?) =>
        _locale.casesLineAppealExpired(text),
      (AppealDeadline.running, AppealExit.ruling, final text?) =>
        _locale.casesLineRuling(text),
      (AppealDeadline.running, _, final text?) => _locale.casesLineAppeal(text),
      (_, AppealExit.formalReply, _) =>
        action?.inPlan ?? false
            ? _locale.casesLineFormalReplyInPlan
            : _locale.casesLineFormalReplyNotInPlan,
      _ => _locale.casesLineAppealNoDeadline,
    };
  }

  /// Прогресс полной карточки: ближайший срок ответа у «ждём ответ», срок
  /// жалобы — у выхода с идущим сроком. Иначе — `null`.
  _Deadline? _deadline(CaseSummary? summary, CaseState state) {
    if (summary == null) return null;

    switch (state.kind) {
      case CaseStateKind.awaitingReply:
        final reply = summary.digest.nearestReply;
        if (reply == null) return null;

        return _build(
          kind: reply.deadlineKind,
          total: reply.deadlineTotal,
          elapsed: reply.elapsed,
          due: _locale.casesLineAwaiting(_date(reply.dueAt)),
        );
      case CaseStateKind.appeal
          when state.appealDeadline == AppealDeadline.running:
        final action = summary.nextAction;
        final due = action?.dueAt;
        if (action == null || due == null) return null;

        return _build(
          kind: action.deadlineKind,
          total: action.deadlineTotal,
          elapsed: action.elapsed,
          due: _locale.casesLineAppeal(_date(due)),
        );
      case _:
        return null;
    }
  }

  _Deadline? _build({
    required TrackDeadlineKind? kind,
    required int? total,
    required int? elapsed,
    required String due,
  }) {
    if (total == null || elapsed == null || total < 1) return null;

    final text = switch (kind) {
      TrackDeadlineKind.workingDays => _locale.submissionsElapsedWorkingDays(
        elapsed,
        total,
      ),
      TrackDeadlineKind.calendarDays => _locale.submissionsElapsedCalendarDays(
        elapsed,
        total,
      ),
      _ => null,
    };
    if (text == null) return null;

    return _Deadline(
      progress: (elapsed / total).clamp(0.0, 1.0),
      elapsed: text,
      due: due,
    );
  }

  String _counter(CaseCounter counter) => switch (counter.kind) {
    CaseCounterKind.appeals => _locale.casesCounterAppeals(counter.count),
    CaseCounterKind.missingData => _locale.casesCounterMissing(counter.count),
    CaseCounterKind.ready => _locale.casesCounterReady(counter.count),
    CaseCounterKind.planStale => _locale.casesPillStale,
    CaseCounterKind.awaitingReply => _locale.casesCounterAwaiting(
      counter.count,
    ),
  };

  String? _withDebtor(String? debtor, String? line) => switch ((debtor, line)) {
    (final name?, final text?) => _locale.casesJoin(name, text),
    (final name?, null) => name,
    (null, final text) => text,
  };

  String _date(DateTime date) => AppDateFormat.dayMonth(date, _dateLocale);
}

class _Deadline {
  const _Deadline({
    required this.progress,
    required this.elapsed,
    required this.due,
  });

  final double progress;
  final String elapsed;
  final String due;
}
