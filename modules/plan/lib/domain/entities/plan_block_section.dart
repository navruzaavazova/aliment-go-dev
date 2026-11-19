import 'package:equatable/equatable.dart';
import 'package:plan/domain/entities/plan_screen_data.dart';

/// Раздел спецблока на S8 (AG-0044, SPEC AG-0044 §2): шаги одного
/// `block_id` под шапкой блока, ниже основных шагов. План один (D74) —
/// раздел собирает клиент.
class PlanBlockSection extends Equatable {
  PlanBlockSection({
    required this.blockId,
    required this.title,
    required List<PlanStepItem> steps,
    required this.caption,
    required this.expandedByDefault,
  }) : steps = List.unmodifiable(steps);

  final String blockId;

  /// Название из банка (`QuestionBank.blocks[].title`).
  final String title;

  /// Шаги блока по `n`, с местной нумерацией 1…N.
  final List<PlanStepItem> steps;

  /// Подпись шапки — первая подходящая (SPEC §2).
  final PlanSectionCaption caption;

  /// Раскрыт, пока пользователь не нажал шапку: есть шаг к подаче или срок
  /// прошёл; в архиве — всегда.
  final bool expandedByDefault;

  int get stepCount => steps.length;

  @override
  List<Object?> get props => [
    blockId,
    title,
    steps,
    caption,
    expandedByDefault,
  ];
}

/// Вид подписи шапки раздела — по старшинству (SPEC AG-0044 §2).
enum PlanSectionCaptionKind {
  /// «Срок подачи прошёл {дата}» — самый ранний прошедший срок.
  overdue,

  /// «{N} шага · подать до {дата}» — ближайший «ПОДАТЬ ДО».
  submitBy,

  /// «{N} шага · ответ до {дата}» — ближайший «ОТВЕТ ДО».
  replyBy,

  /// «Все шаги выполнены» — все шаги с документами поданы, ожидания нет;
  /// ветки, которые ещё не наступили, не в счёт (D77).
  done,

  /// «{N} шага» — без срока; S8 в архиве.
  count,
}

/// Подпись шапки раздела: вид и дата (у [PlanSectionCaptionKind.overdue],
/// [PlanSectionCaptionKind.submitBy] и [PlanSectionCaptionKind.replyBy]).
class PlanSectionCaption extends Equatable {
  const PlanSectionCaption(this.kind, [this.date]);

  final PlanSectionCaptionKind kind;
  final DateTime? date;

  @override
  List<Object?> get props => [kind, date];
}

/// Подсказка о способе подачи над шагом (AG-0044, SPEC §3): по адресату
/// документа каталога — суд или всё остальное.
enum PlanSubmitHint {
  /// ОСП, УФССП, ФССП, прокуратура и прочие — `planSubmitHint`.
  osp,

  /// Суд — К-3.
  court,
}
