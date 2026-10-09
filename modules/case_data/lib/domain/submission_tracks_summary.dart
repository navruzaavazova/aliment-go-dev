import 'package:case_data/domain/entities/case.dart';
import 'package:case_data/domain/entities/submission_due.dart';
import 'package:case_data/domain/entities/submission_tab.dart';
import 'package:case_data/domain/entities/submission_track.dart';

/// Сводка по подачам дела из треков бэкенда (D63): вкладки, счётчики,
/// ближайший срок. Источник для строки «Мои подачи» на S8 и экрана;
/// сама ничего не считает по датам — только раскладывает `state`.
///
/// Подача без трека (нет `id` или трека) — `unknown`: только во «Все».
class SubmissionTracksSummary {
  SubmissionTracksSummary._(this._counts, this.total, this.nearest);

  factory SubmissionTracksSummary.of(Case caseEntity) {
    final counts = <SubmissionTrackState, int>{};
    SubmissionDue? nearest;

    final submissions = caseEntity.facts.submissions;
    for (final submission in submissions) {
      final track = caseEntity.trackOf(submission.id);
      final state = track?.state ?? SubmissionTrackState.unknown;
      counts[state] = (counts[state] ?? 0) + 1;

      final kind = _dueKind(state);
      final dueAt = track?.dueAt;
      if (kind == null || dueAt == null) continue;
      if (nearest == null || dueAt.isBefore(nearest.date)) {
        nearest = SubmissionDue(date: dueAt, kind: kind);
      }
    }

    return SubmissionTracksSummary._(counts, submissions.length, nearest);
  }

  final Map<SubmissionTrackState, int> _counts;

  /// Всего подач — счётчик «Все».
  final int total;

  /// Ближайший идущий срок у `waiting`, `check`, `appeal`; `null` — нет.
  final SubmissionDue? nearest;

  /// Вкладка подачи в [state], кроме «Все»: `sent` и `unknown` — `null`,
  /// только во «Все» — иначе раздел никогда не опустеет (SPEC §3).
  static SubmissionTab? tabOf(SubmissionTrackState state) => switch (state) {
    SubmissionTrackState.waiting ||
    SubmissionTrackState.check ||
    SubmissionTrackState.overdue ||
    SubmissionTrackState.inTransit ||
    SubmissionTrackState.appeal => SubmissionTab.active,
    SubmissionTrackState.closed ||
    SubmissionTrackState.reply ||
    SubmissionTrackState.fulfilled => SubmissionTab.answered,
    SubmissionTrackState.sent || SubmissionTrackState.unknown => null,
  };

  bool get isEmpty => total == 0;

  int count(SubmissionTrackState state) => _counts[state] ?? 0;

  int countIn(SubmissionTab tab) => switch (tab) {
    SubmissionTab.all => total,
    _ =>
      _counts.entries
          .where((entry) => tabOf(entry.key) == tab)
          .fold(0, (sum, entry) => sum + entry.value),
  };

  /// Вкладка по умолчанию: «Активные», если они есть, иначе «С ответом» —
  /// даже пустая (SPEC §2).
  SubmissionTab get defaultTab => countIn(SubmissionTab.active) > 0
      ? SubmissionTab.active
      : SubmissionTab.answered;

  static SubmissionDueKind? _dueKind(SubmissionTrackState state) =>
      switch (state) {
        SubmissionTrackState.waiting ||
        SubmissionTrackState.check => SubmissionDueKind.response,
        SubmissionTrackState.appeal => SubmissionDueKind.appeal,
        _ => null,
      };
}
