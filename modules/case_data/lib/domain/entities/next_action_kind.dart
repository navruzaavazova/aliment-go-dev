import 'package:json_annotation/json_annotation.dart';

/// Вид повода действовать по делу — `NextAction.kind` контракта (D68).
///
/// Значения объявлены по убыванию срочности (SPEC AG-0029 §3, ⏳ Q60 К-2):
/// [rank] — индекс, меньше — срочнее. Порядок поменяет клиент — меняется
/// порядок здесь, сортировка «Сейчас» следует за ним.
enum NextActionKind {
  /// Срок ответа по подаче вышел.
  @JsonValue('response_overdue')
  responseOverdue,

  /// Отказ или определение, срок жалобы идёт.
  @JsonValue('appeal_running')
  appealRunning,

  /// Последний ход закончился `stop`.
  @JsonValue('stop')
  stop,

  /// Документам плана не хватает данных.
  @JsonValue('missing_data')
  missingData,

  /// Готовые документы плана не поданы.
  @JsonValue('ready_to_submit')
  readyToSubmit,

  /// План устарел.
  @JsonValue('plan_stale')
  planStale,

  /// Значение, которого нет в контракте этой версии: повода нет, разбор
  /// не падает (D15).
  unknown;

  /// Срочность: меньше — срочнее. У [unknown] — последний.
  int get rank => index;
}
