import 'package:alimony_core/domain/working_day_calendar.dart';
import 'package:alimony_core/models/enums/deadline_from.dart';
import 'package:alimony_core/models/enums/deadline_kind.dart';
import 'package:alimony_core/models/enums/submission_response.dart';
import 'package:alimony_core/models/facts.dart';
import 'package:alimony_core/models/plan/deadline.dart';
import 'package:alimony_core/models/submission.dart';

/// Дата срока шага плана по подаче из фактов (architecture §6, D54).
///
/// Правило до ответа клиента (⏳ Q41):
/// - подача — `deadline.submission_template_id`; их несколько — самая свежая
///   по `submitted_at`;
/// - `from: delivery` — от `delivered_at`; `from: refusal` — от `response_at`,
///   если ответ — отказ;
/// - дата отсчёта — день 0; `working_days` — N-й рабочий день после неё,
///   `calendar_days` — N суток.
///
/// Не хватает чего-то из этого или дата вне календаря — `null`: срок на экране
/// относительный.
class DeadlineResolver {
  const DeadlineResolver(this._calendar);

  final WorkingDayCalendar _calendar;

  DateTime? resolve(Deadline deadline, Facts facts) {
    final submission = _latestSubmission(
      facts.submissions,
      deadline.submissionTemplateId,
    );
    if (submission == null) return null;

    final start = _startDate(deadline.from, submission);
    if (start == null) return null;

    return switch (deadline.kind) {
      DeadlineKind.workingDays => _calendar.addWorkingDays(
        start,
        deadline.value,
      ),
      DeadlineKind.calendarDays =>
        deadline.value < 1
            ? null
            : _calendar.addCalendarDays(start, deadline.value),
      DeadlineKind.unknown => null,
    };
  }

  static Submission? _latestSubmission(
    List<Submission> submissions,
    String? templateId,
  ) {
    if (templateId == null) return null;

    Submission? latest;
    for (final submission in submissions) {
      if (submission.templateId != templateId) continue;
      if (latest == null ||
          !submission.submittedAt.isBefore(latest.submittedAt)) {
        latest = submission;
      }
    }

    return latest;
  }

  static DateTime? _startDate(DeadlineFrom from, Submission submission) =>
      switch (from) {
        DeadlineFrom.delivery => submission.deliveredAt,
        DeadlineFrom.refusal =>
          submission.response == SubmissionResponse.refusal
              ? submission.responseAt
              : null,
        DeadlineFrom.unknown => null,
      };
}
