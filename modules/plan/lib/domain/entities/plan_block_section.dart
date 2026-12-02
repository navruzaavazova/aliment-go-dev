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
    List<PlanBlockWarning> warnings = const [],
  }) : steps = List.unmodifiable(steps),
       warnings = List.unmodifiable(warnings);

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

  /// Предупреждения блока первыми в разделе, над шагом 1
  /// (`Plan.blocks[].warnings`, D83); пусто — предупреждений нет.
  final List<PlanBlockWarning> warnings;

  int get stepCount => steps.length;

  @override
  List<Object?> get props => [
    blockId,
    title,
    steps,
    caption,
    expandedByDefault,
    warnings,
  ];
}

/// Предупреждение блока (D83): «Досудебный этап не пройден» — заголовок
/// и текст клиента из `notes` банка по коду.
class PlanBlockWarning extends Equatable {
  const PlanBlockWarning({
    required this.code,
    required this.text,
    this.title,
    this.complaintStep,
  });

  final String code;

  /// Заголовок из банка; `null` — кода в банке нет, показан текст модели.
  final String? title;
  final String text;

  /// «Сначала подать жалобы» (К-10) — исходный `n` первого основного шага
  /// с жалобой из каталога, к нему прокручивает кнопка. `null` — кнопки
  /// нет: жалоб в основных шагах нет (⏳ К-40), только чтение или код
  /// не `pretrial_not_passed`.
  final int? complaintStep;

  @override
  List<Object?> get props => [code, title, text, complaintStep];
}

/// Вид подписи шапки раздела — по старшинству (SPEC AG-0044 §2).
enum PlanSectionCaptionKind {
  /// «Срок подачи прошёл {дата}» — самый ранний прошедший срок.
  overdue,

  /// «{N} шага · подать до {дата}» — ближайший «ПОДАТЬ ДО».
  submitBy,

  /// «{N} шага · ответ до {дата}» — ближайший «ОТВЕТ ДО».
  replyBy,

  /// «Все шаги выполнены» — все шаги с документами поданы, ожидания нет
  /// и нет ветки, которая ещё не наступила (D77).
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

/// Подсказка о способе подачи над шагом (AG-0044, SPEC §3) — по адресату
/// документа каталога (D89).
final class PlanSubmitHint extends Equatable {
  const PlanSubmitHint._(this.kind, [this.text]);

  /// Подсказка блока из банка (`notes`, код `submit_hint`) вместо ОСП.
  const PlanSubmitHint.block(String text)
    : this._(PlanSubmitHintKind.block, text);

  /// Линия ФССП — `planSubmitHint` (срок ответа 13).
  static const PlanSubmitHint osp = PlanSubmitHint._(PlanSubmitHintKind.osp);

  /// «Не возбуждено» — `planSubmitHintNotOpened` (6 рабочих дней).
  static const PlanSubmitHint ospNotOpened = PlanSubmitHint._(
    PlanSubmitHintKind.ospNotOpened,
  );

  /// Суд — К-3.
  static const PlanSubmitHint court = PlanSubmitHint._(
    PlanSubmitHintKind.court,
  );

  final PlanSubmitHintKind kind;

  /// Текст клиента у [PlanSubmitHintKind.block]; у остальных — `null`.
  final String? text;

  @override
  List<Object?> get props => [kind, text];
}

/// Вид подсказки о подаче.
enum PlanSubmitHintKind {
  /// ОСП, УФССП, ФССП России и незнакомый адресат — срок ответа 13 рабочих
  /// дней (D86, ответ клиента 27.11 п. 1).
  osp,

  /// ОСП при «Не возбуждено», кроме жалоб, — возбуждение ИП 6 рабочих дней
  /// (3 + 3, ответ 27.11 п. 1, чек-лист 3.3).
  ospNotOpened,

  /// Суд — К-3.
  court,

  /// Текст клиента из банка вместо ОСП — 157 УК (ответ 6), «Арест» (ответ 9).
  block,
}
