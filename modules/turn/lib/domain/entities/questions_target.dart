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
/// вопросы блока с прежними ответами из `facts`. [replyKey] — ход после
/// ответа пристава по шагу блока (AG-0039, П8): вопросов на клиенте нет,
/// сразу ход `{block_id, answers: []}` — что спросить по ответу, решает
/// модель; сам ключ — отпечаток ответа.
class BlockQuestionsTarget extends QuestionsTarget {
  const BlockQuestionsTarget({
    required this.caseId,
    required this.blockId,
    this.isRestart = false,
    this.replyKey,
  }) : assert(
         !(isRestart && replyKey != null),
         '«Пройти заново» и ход после ответа — разные входы',
       );

  @override
  final String caseId;

  final String blockId;
  final bool isRestart;
  final String? replyKey;

  bool get afterReply => replyKey != null;

  /// Не похож на `turn_id` (uuid): черновик раунда и блока не путаются.
  /// У хода после ответа — свой ключ с отпечатком ответа: не затирает
  /// недописанные ответы входа из S8; «Повторить» того же ответа — тот же
  /// ключ идемпотентности, исправленный ответ — новый ход (ревью AG-0039).
  @override
  String get draftKey => switch (replyKey) {
    final reply? => 'block-reply:$caseId:$blockId:$reply',
    null => 'block:$caseId:$blockId',
  };

  @override
  List<Object?> get props => [caseId, blockId, isRestart, replyKey];
}
