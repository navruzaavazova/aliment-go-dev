import 'package:equatable/equatable.dart';

/// Состояние строки спецблока в «Что ещё можно сделать» (D74).
enum PlanBlockState {
  /// Шаги блока в плане — «Раздел ниже», тап раскрывает раздел блока
  /// и прокручивает к нему (AG-0044).
  inPlan,

  /// Блока в плане нет — тап открывает вопросы блока.
  notStarted,

  /// Блок закрыт по ответам — «Пройти заново».
  closed,
}

/// Строка спецблока на S8 (AG-0037, D74, макет AG-0035 П1): что рисовать
/// и куда вести — уже посчитано.
class PlanBlockItem extends Equatable {
  const PlanBlockItem({
    required this.blockId,
    required this.title,
    required this.state,
    this.hint,
    this.closedReason,
  });

  final String blockId;

  /// Название из банка.
  final String title;

  final PlanBlockState state;

  /// Пояснение «не начат» — `QuestionBlock.hint` (наш текст, ⏳ Q72).
  final String? hint;

  /// Причина закрытия — текст клиента по `reason_code`; кода нет в банке —
  /// `null`, строка без причины.
  final String? closedReason;

  @override
  List<Object?> get props => [blockId, title, state, hint, closedReason];
}

/// «Перейти к блоку «…»» у шага (`PlanStep.go_to_block`, D74).
class PlanBlockLink extends Equatable {
  const PlanBlockLink({
    required this.blockId,
    required this.title,
    this.isClosed = false,
    this.inPlan = false,
  });

  final String blockId;
  final String title;

  /// Блок закрыт в этом плане — вопросы открываются как «Пройти заново».
  final bool isClosed;

  /// Блок уже в плане: переход раскрывает его раздел и прокручивает к нему,
  /// как строка «в плане», а не запускает ход (ревью AG-0037, AG-0044).
  final bool inPlan;

  @override
  List<Object?> get props => [blockId, title, isClosed, inPlan];
}
