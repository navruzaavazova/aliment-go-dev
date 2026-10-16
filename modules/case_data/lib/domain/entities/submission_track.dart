import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

/// Срок и состояние подачи `facts.submissions[]` — `SubmissionTrack`
/// контракта (D63). Считает бэкенд на дату запроса; клиент только показывает.
class SubmissionTrack extends Equatable {
  const SubmissionTrack({
    required this.submissionId,
    required this.state,
    required this.deadlineKind,
    required this.exitInPlan,
    this.deadlineFrom,
    this.deadlineTotal,
    this.elapsed,
    this.dueAt,
    this.exitTemplateId,
  });

  /// `facts.submissions[].id` подачи.
  final String submissionId;
  final SubmissionTrackState state;
  final TrackDeadlineKind deadlineKind;

  /// От чего отсчёт: вручения или даты ответа; `null` — срока нет.
  final TrackDeadlineFrom? deadlineFrom;

  /// Срок в днях вида [deadlineKind]; `null` — срока нет.
  final int? deadlineTotal;

  /// Прошло дней того же вида на дату запроса.
  final int? elapsed;

  /// Местная дата срока, без времени.
  final DateTime? dueAt;

  /// Документ-выход у `overdue`, `appeal`, `closed`, иначе `null`.
  final String? exitTemplateId;

  /// [exitTemplateId] есть среди документов текущего плана.
  final bool exitInPlan;

  @override
  List<Object?> get props => [
    submissionId,
    state,
    deadlineKind,
    deadlineFrom,
    deadlineTotal,
    elapsed,
    dueAt,
    exitTemplateId,
    exitInPlan,
  ];
}

/// Состояние подачи — им выбираются вкладка и вид карточки «Мои подачи».
enum SubmissionTrackState {
  /// Ждём ответа, срок идёт.
  @JsonValue('waiting')
  waiting,

  /// Проверка по 157 УК.
  @JsonValue('check')
  check,

  /// Срок вышел, ответа нет.
  @JsonValue('overdue')
  overdue,

  /// Почтой, вручения ещё не было — срок не идёт.
  @JsonValue('in_transit')
  inTransit,

  /// Отказ или определение — идёт срок жалобы.
  @JsonValue('appeal')
  appeal,

  /// Отписка, справка, уведомление (D67), отказ без срока или истёкший
  /// срок жалобы. `reply` удалён из контракта — читается как [unknown].
  @JsonValue('closed')
  closed,

  /// Требование выполнено.
  @JsonValue('fulfilled')
  fulfilled,

  /// Второстепенный адресат — сроки не отслеживаем.
  @JsonValue('sent')
  sent,

  /// Значение, которого нет в контракте этой версии: карточка без статуса.
  unknown,
}

/// Вид срока подачи.
enum TrackDeadlineKind {
  @JsonValue('working_days')
  workingDays,

  @JsonValue('calendar_days')
  calendarDays,

  /// Срока нет.
  @JsonValue('none')
  none,

  unknown,
}

/// От чего отсчитывается срок подачи.
enum TrackDeadlineFrom {
  /// От `delivered_at`.
  @JsonValue('delivery')
  delivery,

  /// От `response_at` отказа.
  @JsonValue('refusal')
  refusal,

  /// От `response_at` определения.
  @JsonValue('decision')
  decision,

  unknown,
}
