import 'package:equatable/equatable.dart';
import 'package:turn/domain/entities/turn_target.dart';

/// С чем открыт S7: раунд хода с `need_info` или вопросы спецблока
/// без хода (D74).
sealed class QuestionsTarget extends Equatable {
  const QuestionsTarget();

  String get caseId;

  /// Ключ черновика ответов: у раунда — `turn_id`, у блока — дело и блок.
  String get draftKey;
}

/// Раунд хода [turn] с `need_info` — в том числе вопросы блока, которые
/// модель включила сама (`NeedInfoResult.block_id`).
class RoundQuestionsTarget extends QuestionsTarget {
  const RoundQuestionsTarget(this.turn);

  final TurnTarget turn;

  @override
  String get caseId => turn.caseId;

  @override
  String get draftKey => turn.turnId;

  @override
  List<Object?> get props => [turn];
}

/// Вопросы спецблока [blockId] — вход из списка S8 или «Перейти к блоку»
/// (AG-0037, D74). [isRestart] — «Пройти заново» у закрытого блока: все
/// вопросы блока с прежними ответами из `facts`.
class BlockQuestionsTarget extends QuestionsTarget {
  const BlockQuestionsTarget({
    required this.caseId,
    required this.blockId,
    this.isRestart = false,
  });

  @override
  final String caseId;

  final String blockId;
  final bool isRestart;

  /// Не похож на `turn_id` (uuid): черновик раунда и блока не путаются.
  @override
  String get draftKey => 'block:$caseId:$blockId';

  @override
  List<Object?> get props => [caseId, blockId, isRestart];
}
