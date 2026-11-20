import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

/// Спецблок банка (`QuestionBlock` контракта, D74): строка «Что ещё можно
/// сделать» на S8, метка шага и шапка S7 «{title} · вопросы».
class QuestionBlock extends Equatable {
  QuestionBlock({
    required this.id,
    required this.title,
    required this.hint,
    required this.order,
    List<BlockClosedReason> closedReasons = const [],
    List<BlockChecklist> checklists = const [],
    List<BlockInstruction> instructions = const [],
    List<BlockNote> notes = const [],
  }) : closedReasons = List.unmodifiable(closedReasons),
       checklists = List.unmodifiable(checklists),
       instructions = List.unmodifiable(instructions),
       notes = List.unmodifiable(notes);

  final String id;
  final String title;

  /// Пояснение строки «не начат» — наш текст, ⏳ Q72.
  final String hint;

  /// Порядок блоков у клиента.
  final int order;

  /// Причины закрытия — `Plan.blocks[].reason_code`; тексты клиента 🔒.
  final List<BlockClosedReason> closedReasons;

  /// Чек-листы шагов блока — `PlanStep.checklist_id` (AG-0038).
  final List<BlockChecklist> checklists;

  /// Инструкции клиента — `PlanStep.howto_id` (D82); у банка до v4 — пусто.
  final List<BlockInstruction> instructions;

  /// Фиксированные плашки — `PlanStep.warnings[].code` (D82); у банка
  /// до v4 — пусто.
  final List<BlockNote> notes;

  /// Текст причины закрытия [code]; `null` — кода в банке нет.
  String? closedReasonText(String? code) {
    for (final reason in closedReasons) {
      if (reason.code == code) return reason.text;
    }

    return null;
  }

  @override
  List<Object?> get props => [
    id,
    title,
    hint,
    order,
    closedReasons,
    checklists,
    instructions,
    notes,
  ];
}

/// Причина закрытия блока: [code] ставит модель, [text] — клиента.
class BlockClosedReason extends Equatable {
  const BlockClosedReason({required this.code, required this.text});

  final String code;
  final String text;

  @override
  List<Object?> get props => [code, text];
}

/// Чек-лист шага блока: пункты — клиента 🔒.
class BlockChecklist extends Equatable {
  BlockChecklist({required this.id, required List<String> items})
    : items = List.unmodifiable(items);

  final String id;
  final List<String> items;

  @override
  List<Object?> get props => [id, items];
}

/// Инструкция клиента в шаге (D82). Вид задаёт сама инструкция: есть
/// [steps] — кнопка «[title]» в шаге и шит ([isSheet]); нет — плашка
/// с [text] в шаге. Тексты — клиента 🔒 и «наш текст» связок (README банка).
class BlockInstruction extends Equatable {
  BlockInstruction({
    required this.id,
    required this.title,
    this.subtitle,
    this.text,
    List<BlockInstructionStep> steps = const [],
    this.note,
    this.link,
  }) : steps = List.unmodifiable(steps);

  final String id;

  /// Подпись кнопки в шаге; у плашки не показывается.
  final String title;

  /// Подзаголовок шита.
  final String? subtitle;

  /// Текст плашки в шаге — как есть.
  final String? text;

  /// Шаги шита по порядку.
  final List<BlockInstructionStep> steps;

  /// Строка-совет под шагами шита.
  final String? note;

  /// Id сайта (`StepLink`) строкой — модуль банка от ядра не зависит.
  final String? link;

  /// Кнопка и шит, а не плашка в шаге.
  bool get isSheet => steps.isNotEmpty;

  @override
  List<Object?> get props => [id, title, subtitle, text, steps, note, link];
}

/// Шаг инструкции: текст и, под ним, текст для копирования [quote] —
/// без кавычек-ёлочек, с плейсхолдерами `{{путь|по умолчанию}}`.
class BlockInstructionStep extends Equatable {
  const BlockInstructionStep({required this.text, this.quote});

  final String text;
  final String? quote;

  @override
  List<Object?> get props => [text, quote];
}

/// Фиксированная плашка шага по коду (D82): [title] и [text] — клиента
/// или «наш текст» из банка, текст модели у такого кода не показывается.
class BlockNote extends Equatable {
  const BlockNote({
    required this.code,
    required this.tone,
    required this.text,
    this.title,
  });

  final String code;

  /// Вид плашки; незнакомый в банке — [BlockNoteTone.neutral].
  final BlockNoteTone tone;

  /// Заголовок; `null` — у юриста «Нужна помощь юриста» приложения.
  final String? title;
  final String text;

  @override
  List<Object?> get props => [code, tone, title, text];
}

/// Вид фиксированной плашки (`BlockNote.tone`).
enum BlockNoteTone {
  /// Жёлтая плашка юриста с «Обратиться к юристу».
  @JsonValue('lawyer')
  lawyer,

  /// Нейтральная справка.
  @JsonValue('neutral')
  neutral,

  /// Значение вне перечня: в сущности банка не бывает — маппер ставит
  /// [neutral] (D15).
  unknown,
}
