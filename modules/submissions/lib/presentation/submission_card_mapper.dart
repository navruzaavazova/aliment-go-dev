import 'dart:ui';

import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:common_base/localization.dart';
import 'package:submissions/domain/entities/submission_item.dart';
import 'package:submissions/presentation/submission_card_view.dart';

/// Подача → строки карточки по состоянию трека (SPEC AG-0023 §3, §6).
///
/// Сроки и состояние считает бэкенд (D63) — маппер только подписывает.
/// Сутки (`calendar_days`) — «решение», выделенная мета; у отказа вид —
/// по `refusal_kind`: ОПРЕДЕЛЕНИЕ у мотивированного, у 157 УК —
/// «постановление». Выход «в плане» — с «Документ добавлен в план.»,
/// кроме определения (в SPEC §6 без неё). Незнакомое состояние — без
/// статуса, нажатие открывает правку.
class SubmissionCardMapper {
  const SubmissionCardMapper(this._locale, this._dateLocale);

  /// Категория документов 157 УК в каталоге (D59).
  static const String uk157Category = 'uk_157';

  final AppLocalizations _locale;
  final Locale _dateLocale;

  /// [isReadOnly] — дело завершено (AG-0031, Д-111): без ссылок, выхода
  /// и жалобы (выход «Открыть» на S9 тоже — ⏳ Д-116); у подачи со сроком справа «срок не идёт», прогресс — как
  /// прислал сервер (на дату завершения); у подачи без срока — без «Срок
  /// ответа — …»: ответа больше не ждём (ревью AG-0054, часть 2).
  SubmissionCardView map(SubmissionItem item, {bool isReadOnly = false}) {
    final view = _map(item);

    return isReadOnly
        ? _readOnly(view, hasResponseTerm: _responseTermOf(item) != null)
        : view;
  }

  SubmissionCardView _readOnly(
    SubmissionCardView view, {
    required bool hasResponseTerm,
  }) => SubmissionCardView(
    title: view.title,
    subtitle: view.subtitle,
    status: view.status,
    progress: view.progress,
    metaStart: view.metaStart,
    metaEnd: view.progress == null
        ? view.metaEnd
        : _locale.submissionsDeadlineFrozen,
    isMetaStartStrong: view.isMetaStartStrong,
    note: hasResponseTerm ? null : view.note,
    hasErrorBorder: view.hasErrorBorder,
  );

  SubmissionCardView _map(SubmissionItem item) {
    final base = SubmissionCardView(
      title:
          item.document?.title ??
          _locale.intakeSubmissionNotInCatalog(item.submission.templateId),
      subtitle: _subtitle(item),
    );
    final track = item.track;
    if (track == null) return base;

    return switch (track.state) {
      SubmissionTrackState.waiting ||
      SubmissionTrackState.check => _running(base, item, track),
      SubmissionTrackState.overdue => _overdue(base, item, track),
      SubmissionTrackState.inTransit => base.copyWith(
        status: _pill(
          _locale.submissionsStatusInTransit,
          SubmissionStatusKind.neutral,
        ),
        note: _locale.submissionsInTransitNote,
        link: item.canEdit
            ? SubmissionCardLink.addDelivery
            : SubmissionCardLink.none,
      ),
      SubmissionTrackState.appeal => _appeal(base, item, track),
      SubmissionTrackState.closed => _closed(base, item, track),
      SubmissionTrackState.fulfilled => base.copyWith(
        status: _pill(
          _locale.submissionsStatusFulfilled,
          SubmissionStatusKind.success,
        ),
      ),
      SubmissionTrackState.sent => base.copyWith(
        status: _pill(
          _locale.submissionsStatusSent,
          SubmissionStatusKind.neutral,
        ),
        note: _locale.submissionsSentNote,
      ),
      SubmissionTrackState.unknown => base,
    };
  }

  /// ЖДЁМ и ПРОВЕРКА — срок идёт. Срока у трека нет (прокуратура, Минюст,
  /// Росимущество, уполномоченный — ответ 1 от 27.11): без полосы и меты,
  /// подпись «Срок ответа — {response_term}» из каталога (SPEC AG-0054 §4).
  SubmissionCardView _running(
    SubmissionCardView base,
    SubmissionItem item,
    SubmissionTrack track,
  ) {
    final isCheck = track.state == SubmissionTrackState.check;
    final responseTerm = _responseTermOf(item);
    final isCalendar = _isCalendar(track);
    final due = _dueText(track);

    return base.copyWith(
      status: _pill(
        isCheck
            ? _locale.submissionsStatusCheck
            : _locale.submissionsStatusWaiting,
        SubmissionStatusKind.wait,
      ),
      progress: _progress(track),
      metaStart: _elapsed(track),
      metaEnd: due == null
          ? null
          : isCalendar
          ? _locale.submissionsDecisionDue(due)
          : _locale.submissionsResponseDue(due),
      isMetaStartStrong: isCalendar,
      note: isCheck
          ? _locale.submissionsCheckNote
          : responseTerm == null
          ? null
          : _locale.submissionsResponseTerm(responseTerm),
    );
  }

  /// СРОК ВЫШЕЛ — граница error, «Открыть жалобу» и «Ответ пришёл».
  SubmissionCardView _overdue(
    SubmissionCardView base,
    SubmissionItem item,
    SubmissionTrack track,
  ) {
    final isCalendar = _isCalendar(track);
    final due = _dueText(track);

    return base.copyWith(
      status: _pill(
        _locale.submissionsStatusOverdue,
        SubmissionStatusKind.error,
      ),
      progress: 1,
      metaStart: _elapsed(track),
      metaEnd: due == null
          ? null
          : isCalendar
          ? _locale.submissionsDecisionOverdue(due)
          : _locale.submissionsResponseOverdue(due),
      isMetaStartStrong: isCalendar,
      isMetaEndError: true,
      exitText: isCalendar
          ? _locale.submissionsExitOverdueDecision
          : _locale.submissionsExitOverdue,
      exitAction: track.exitTemplateId == null
          ? SubmissionExitAction.none
          : SubmissionExitAction.openComplaint,
      link: item.canEdit
          ? SubmissionCardLink.responseArrived
          : SubmissionCardLink.none,
      hasErrorBorder: true,
    );
  }

  /// ОТКАЗ / ОПРЕДЕЛЕНИЕ — идёт срок жалобы.
  SubmissionCardView _appeal(
    SubmissionCardView base,
    SubmissionItem item,
    SubmissionTrack track,
  ) {
    final due = _dueText(track);

    return base.copyWith(
      status: _refusalStatus(item),
      progress: _progress(track),
      metaStart: _elapsed(track),
      metaEnd: due == null
          ? null
          : track.deadlineFrom == TrackDeadlineFrom.decision
          ? _locale.submissionsCourtAppealDue(due)
          : _locale.submissionsAppealDue(due),
      isMetaStartStrong: _isCalendar(track),
      exitText: _exitText(item),
      exitAction: _openAction(track),
    );
  }

  /// ОТПИСКА / СПРАВКА / УВЕДОМЛЕНИЕ / ОТКАЗ / ОПРЕДЕЛЕНИЕ — срока нет
  /// или он истёк. Справка и уведомление — как отписка (D67).
  SubmissionCardView _closed(
    SubmissionCardView base,
    SubmissionItem item,
    SubmissionTrack track,
  ) {
    final due = _dueText(track);
    final isAppealExpired =
        track.deadlineFrom == TrackDeadlineFrom.refusal ||
        track.deadlineFrom == TrackDeadlineFrom.decision;
    final noAppealLabel = switch (item.submission.response) {
      SubmissionResponse.formalReply => _locale.submissionsStatusFormalReply,
      SubmissionResponse.certificate => _locale.submissionsStatusCertificate,
      SubmissionResponse.notice => _locale.submissionsStatusNotice,
      _ => null,
    };

    return base.copyWith(
      status: noAppealLabel == null
          ? _refusalStatus(item)
          : _pill(noAppealLabel, SubmissionStatusKind.error),
      note: isAppealExpired && due != null
          ? _locale.submissionsAppealExpired(due)
          : null,
      exitText: _exitText(item),
      exitAction: _openAction(track),
    );
  }

  String? _dueText(SubmissionTrack track) {
    final due = track.dueAt;

    return due == null ? null : AppDateFormat.dayMonth(due, _dateLocale);
  }

  static bool _isCalendar(SubmissionTrack track) =>
      track.deadlineKind == TrackDeadlineKind.calendarDays;

  static SubmissionStatusView _pill(String label, SubmissionStatusKind kind) =>
      SubmissionStatusView(label, kind);

  /// «Подано лично D» / «Почтой D» / «Почтой · отправлено D» и ответ.
  String _subtitle(SubmissionItem item) {
    final submission = item.submission;
    final sent = AppDateFormat.date(submission.submittedAt, _dateLocale);
    final submitted = switch (submission.channel) {
      SubmissionChannel.post when submission.deliveredAt == null =>
        _locale.submissionsSentByPost(sent),
      SubmissionChannel.post => _locale.submissionsSubmittedByPost(sent),
      _ => _locale.submissionsSubmittedInPerson(sent),
    };
    final answeredAt = submission.responseAt;
    if (answeredAt == null) return submitted;

    final date = AppDateFormat.date(answeredAt, _dateLocale);
    final answer = switch (submission.response) {
      SubmissionResponse.refusal when _isUk157(item) =>
        _locale.submissionsAnswerResolution(date),
      SubmissionResponse.refusal
          when submission.refusalKind == RefusalKind.motivated =>
        _locale.submissionsAnswerDecision(date),
      SubmissionResponse.refusal => _locale.submissionsAnswerRefusal(date),
      SubmissionResponse.certificate => _locale.submissionsAnswerCertificate(
        date,
      ),
      SubmissionResponse.notice => _locale.submissionsAnswerNotice(date),
      SubmissionResponse.none => null,
      _ => _locale.submissionsAnswerReply(date),
    };

    return answer == null
        ? submitted
        : _locale.submissionsSubtitleWithAnswer(submitted, answer);
  }

  SubmissionStatusView _refusalStatus(SubmissionItem item) => _pill(
    item.submission.refusalKind == RefusalKind.motivated
        ? _locale.submissionsStatusDecision
        : _locale.submissionsStatusRefusal,
    SubmissionStatusKind.error,
  );

  /// Текст строки-выхода у отписки, справки, уведомления и отказа; выхода
  /// нет — `null`.
  String? _exitText(SubmissionItem item) {
    final track = item.track;
    if (track?.exitTemplateId == null) return null;

    final submission = item.submission;
    final kind = submission.refusalKind;
    final text = switch (submission.response) {
      SubmissionResponse.formalReply => _locale.submissionsExitFormalReply,
      SubmissionResponse.certificate => _locale.submissionsExitCertificate,
      SubmissionResponse.notice => _locale.submissionsExitNotice,
      SubmissionResponse.refusal when _isUk157(item) =>
        _locale.submissionsExitResolution,
      // Постановление в рамках ФЗ-229 — путь 1 из двух (К-26): второй,
      // адм. иск, без текста до ⏳ Q77 (D75).
      SubmissionResponse.refusal
          when kind == RefusalKind.motivated ||
              kind == RefusalKind.unmotivated =>
        _locale.submissionsExitMotivated,
      _ => _locale.submissionsExitRefusal(track?.deadlineTotal ?? 10),
    };
    final inPlan =
        (track?.exitInPlan ?? false) && kind != RefusalKind.motivated;

    return inPlan ? _locale.submissionsExitInPlan(text) : text;
  }

  static SubmissionExitAction _openAction(SubmissionTrack track) =>
      track.exitTemplateId == null
      ? SubmissionExitAction.none
      : SubmissionExitAction.open;

  /// Срок ответа из каталога у «Ждём» без срока (прокуратура и ведомства,
  /// ответ 1 от 27.11) — подпись карточки; у остальных — `null`.
  static String? _responseTermOf(SubmissionItem item) =>
      item.track?.state == SubmissionTrackState.waiting &&
          item.track?.dueAt == null
      ? item.document?.responseTerm
      : null;

  static double? _progress(SubmissionTrack track) {
    final total = track.deadlineTotal;
    final elapsed = track.elapsed;
    if (total == null || elapsed == null || total < 1) return null;

    return (elapsed / total).clamp(0.0, 1.0);
  }

  String? _elapsed(SubmissionTrack track) {
    final total = track.deadlineTotal;
    final elapsed = track.elapsed;
    if (total == null || elapsed == null) return null;

    return switch (track.deadlineKind) {
      TrackDeadlineKind.workingDays => _locale.submissionsElapsedWorkingDays(
        elapsed,
        total,
      ),
      TrackDeadlineKind.calendarDays => _locale.submissionsElapsedCalendarDays(
        elapsed,
        total,
      ),
      TrackDeadlineKind.none || TrackDeadlineKind.unknown => null,
    };
  }

  static bool _isUk157(SubmissionItem item) =>
      item.document?.category == uk157Category;
}
