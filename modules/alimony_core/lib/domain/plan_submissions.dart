import 'package:alimony_core/models/submission.dart';

/// Какая подача из `Facts.submissions` относится к документу плана (D62).
///
/// Подача и документ плана сопоставляются по `template_id`; `plan_step_id`
/// в подаче нет. Подачи до плана — история (из анкеты или к прошлому плану):
/// модель могла предложить тот же документ снова, ПОДАНО они не дают.
abstract final class PlanSubmissions {
  /// Последняя подача [templateId] по `submitted_at`, при равенстве —
  /// последняя в списке (подачи дописываются в конец). [since] — только
  /// подачи не раньше этого **дня**; `null` — все.
  static Submission? latest(
    List<Submission> submissions,
    String templateId, {
    DateTime? since,
  }) {
    final sinceDay = since == null ? null : _dateOnly(since);

    Submission? latest;
    for (final submission in submissions) {
      if (submission.templateId != templateId) continue;
      if (sinceDay != null &&
          _dateOnly(submission.submittedAt).isBefore(sinceDay)) {
        continue;
      }
      if (latest == null ||
          !submission.submittedAt.isBefore(latest.submittedAt)) {
        latest = submission;
      }
    }

    return latest;
  }

  /// Подача документа [templateId] по плану, созданному в [planCreatedAt]:
  /// последняя, сделанная не раньше [planDay].
  static Submission? latestSince(
    List<Submission> submissions,
    String templateId,
    DateTime planCreatedAt,
  ) => latest(submissions, templateId, since: planDay(planCreatedAt));

  /// День плана — местная дата [planCreatedAt] без времени. Раньше него
  /// подача — не по этому плану: ПОДАНО не даёт, отметить её с S9 нельзя.
  ///
  /// `submitted_at` — дата без времени, `created_at` — момент: сравниваются
  /// дни, иначе подача «сегодня» оказалась бы раньше сегодняшнего плана.
  static DateTime planDay(DateTime planCreatedAt) =>
      _dateOnly(planCreatedAt.toLocal());

  static DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);
}
