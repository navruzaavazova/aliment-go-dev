import 'package:equatable/equatable.dart';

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
  }) : closedReasons = List.unmodifiable(closedReasons),
       checklists = List.unmodifiable(checklists);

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
