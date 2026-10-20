import 'package:case_data/domain/entities/next_action_kind.dart';
import 'package:equatable/equatable.dart';

/// Старший повод действовать по делу — `CaseSummary.next_action` (D68).
///
/// Считает сервер на дату запроса; поля, неприменимые к [kind], — `null`.
/// ПДн нет: только id, даты и счётчики.
class NextAction extends Equatable {
  const NextAction({
    required this.kind,
    this.turnId,
    this.submissionId,
    this.templateId,
    this.inPlan,
    this.dueAt,
    this.documents,
  });

  final NextActionKind kind;

  /// `stop` — ход со `stop`; остальные — ход текущего плана, по нему
  /// открывается S8. `null` — плана нет.
  final String? turnId;

  /// Подача — у `response_overdue` и `appeal_running`.
  final String? submissionId;

  /// Документ-выход (жалоба) — у `response_overdue` и `appeal_running`.
  final String? templateId;

  /// [templateId] есть среди документов текущего плана: S9 со шагом плана,
  /// иначе — S9 шаблона из каталога.
  final bool? inPlan;

  /// Местная дата без времени: `response_overdue` — когда вышел срок
  /// ответа, `appeal_running` — последний день срока жалобы.
  final DateTime? dueAt;

  /// `missing_data` — сколько документов ждут данных, `ready_to_submit` —
  /// сколько готовых не подано.
  final int? documents;

  @override
  List<Object?> get props => [
    kind,
    turnId,
    submissionId,
    templateId,
    inPlan,
    dueAt,
    documents,
  ];
}
