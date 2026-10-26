import 'package:case_data/domain/entities/exit_reason.dart';
import 'package:case_data/domain/entities/next_action_kind.dart';
import 'package:case_data/domain/entities/submission_track.dart';
import 'package:equatable/equatable.dart';

/// Старший повод действовать по делу — `CaseSummary.next_action` (D68, D69).
///
/// Считает сервер на дату запроса; поля, неприменимые к [kind], — `null`.
/// ПДн нет: только id, даты и счётчики.
class NextAction extends Equatable {
  const NextAction({
    required this.kind,
    this.turnId,
    this.submissionId,
    this.exitReason,
    this.responseAt,
    this.templateId,
    this.inPlan,
    this.dueAt,
    this.deadlineKind,
    this.deadlineTotal,
    this.elapsed,
    this.documents,
  });

  final NextActionKind kind;

  /// `stop` — ход со `stop`; остальные — ход текущего плана, по нему
  /// открывается S8. `null` — плана нет.
  final String? turnId;

  /// Подача — у `response_overdue` и `appeal_running`.
  final String? submissionId;

  /// Что пришло в ответ — у `appeal_running` (D69).
  final ExitReason? exitReason;

  /// Дата ответа пристава — у `appeal_running`: порядок дел без срока
  /// жалобы на S2.
  final DateTime? responseAt;

  /// Документ-выход (жалоба) — у `response_overdue` и `appeal_running`.
  final String? templateId;

  /// [templateId] есть среди документов текущего плана: S9 со шагом плана,
  /// иначе — S9 шаблона из каталога.
  final bool? inPlan;

  /// Местная дата без времени: `response_overdue` — когда вышел срок
  /// ответа, `appeal_running` — последний день срока жалобы. У ответа без
  /// срока жалобы — `null`; раньше сегодня — срок жалобы истёк (D69).
  final DateTime? dueAt;

  /// Срок жалобы `appeal_running`, пока идёт: вид, длина и сколько прошло —
  /// прогресс полной карточки. Иначе `null`.
  final TrackDeadlineKind? deadlineKind;
  final int? deadlineTotal;
  final int? elapsed;

  /// `missing_data` — сколько документов ждут данных, `ready_to_submit` —
  /// сколько готовых не подано.
  final int? documents;

  @override
  List<Object?> get props => [
    kind,
    turnId,
    submissionId,
    exitReason,
    responseAt,
    templateId,
    inPlan,
    dueAt,
    deadlineKind,
    deadlineTotal,
    elapsed,
    documents,
  ];
}
