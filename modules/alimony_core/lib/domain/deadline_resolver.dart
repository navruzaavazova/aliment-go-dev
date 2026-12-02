import 'package:alimony_core/domain/deadline_anchors.dart';
import 'package:alimony_core/domain/plan_submissions.dart';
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
///   по `submitted_at` ([PlanSubmissions.latest]);
/// - `from: delivery` — от `delivered_at`; `from: refusal` — от `response_at`,
///   если ответ — отказ;
/// - `from: writ_received` — от `enforcement.writ_received_at` при
///   `writ_sent: true`, подача не нужна: срок возбуждения производства
///   (AG-0034, D73). Лист не направлен — срока нет, даже если дата
///   в деле осталась: правка готового дела скрытое не стирает (D84),
///   и так же считает `WritInitiationDeadline` (ревью AG-0055);
/// - `from: last_reply`, `arrest_imposed`, `appraisal_done`,
///   `ruling_received` — от даты из ответов спецблока ([DeadlineAnchors]):
///   последний ответ пристава (q22_3, срок административного иска, AG-0047,
///   D83), наложение ареста и оценка (q12_7, q12_8), новое определение
///   по КоАП (q15_3) — D89. Ветку `facts.blocks` ядро не разбирает, даты
///   достаёт вызывающий из сырых фактов. Даты нет — срока нет;
/// - дата отсчёта — день 0; `working_days` — N-й рабочий день после неё,
///   `calendar_days` — N суток, `months` — по ст. 16 ФЗ-229
///   ([WorkingDayCalendar.addMonths], ⏳ Q103).
///
/// Не хватает чего-то из этого или дата вне календаря — `null`: срок на экране
/// относительный.
class DeadlineResolver {
  const DeadlineResolver(this._calendar);

  final WorkingDayCalendar _calendar;

  DateTime? resolve(
    Deadline deadline,
    Facts facts, {
    DeadlineAnchors anchors = const DeadlineAnchors(),
  }) {
    final start = switch (deadline.from) {
      DeadlineFrom.writReceived =>
        facts.enforcement?.writSent == true
            ? facts.enforcement?.writReceivedAt
            : null,
      DeadlineFrom.lastReply ||
      DeadlineFrom.arrestImposed ||
      DeadlineFrom.appraisalDone ||
      DeadlineFrom.rulingReceived => anchors.of(deadline.from),
      DeadlineFrom.delivery ||
      DeadlineFrom.refusal ||
      DeadlineFrom.unknown => _submissionStart(deadline, facts),
    };
    if (start == null) return null;

    return _due(deadline, start);
  }

  /// Срок ответа по подаче, врученной [deliveredAt], — подпись под датой
  /// вручения на форме S4.5b до сохранения (D62, D63). Только отсчёт
  /// от вручения: `working_days` — N-й рабочий день, `calendar_days` —
  /// N суток, `months` — по ст. 16 ФЗ-229. Срок от отказа или неизвестный
  /// вид — `null`, как и дата вне календаря. После записи срок подачи —
  /// `due_at` трека бэкенда.
  DateTime? dueAfterDelivery(Deadline deadline, DateTime deliveredAt) {
    if (deadline.from != DeadlineFrom.delivery) return null;

    return _due(deadline, deliveredAt);
  }

  DateTime? _due(Deadline deadline, DateTime start) => switch (deadline.kind) {
    DeadlineKind.workingDays => _calendar.addWorkingDays(start, deadline.value),
    DeadlineKind.calendarDays =>
      deadline.value < 1
          ? null
          : _calendar.addCalendarDays(start, deadline.value),
    DeadlineKind.months => _calendar.addMonths(start, deadline.value),
    DeadlineKind.unknown => null,
  };

  static DateTime? _submissionStart(Deadline deadline, Facts facts) {
    final templateId = deadline.submissionTemplateId;
    if (templateId == null) return null;

    final submission = PlanSubmissions.latest(facts.submissions, templateId);
    if (submission == null) return null;

    return _startDate(deadline.from, submission);
  }

  static DateTime? _startDate(DeadlineFrom from, Submission submission) =>
      switch (from) {
        DeadlineFrom.delivery => submission.deliveredAt,
        DeadlineFrom.refusal =>
          submission.response == SubmissionResponse.refusal
              ? submission.responseAt
              : null,
        DeadlineFrom.writReceived ||
        DeadlineFrom.lastReply ||
        DeadlineFrom.arrestImposed ||
        DeadlineFrom.appraisalDone ||
        DeadlineFrom.rulingReceived ||
        DeadlineFrom.unknown => null,
      };
}
