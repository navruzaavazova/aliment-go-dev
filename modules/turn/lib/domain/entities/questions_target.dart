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
/// модель; сам ключ — отпечаток ответа. [ask] — шаг-отметка «по кнопке»
/// (`PlanStep.ask`, D89): вопросы `on_demand` с зависимыми по `show_if`,
/// отвеченные — заново, скрытые уходят `null`.
class BlockQuestionsTarget extends QuestionsTarget {
  const BlockQuestionsTarget({
    required this.caseId,
    required this.blockId,
    this.isRestart = false,
    this.replyKey,
  }) : ask = const [],
       assert(
         !(isRestart && replyKey != null),
         '«Пройти заново» и ход после ответа — разные входы',
       );

  /// Шаг-отметка «по кнопке» (D89): только вопросы [ask], без «Пройти
  /// заново» и хода после ответа — совместить их нельзя конструкцией.
  const BlockQuestionsTarget.ask({
    required this.caseId,
    required this.blockId,
    required this.ask,
  }) : isRestart = false,
       replyKey = null;

  @override
  final String caseId;

  final String blockId;
  final bool isRestart;
  final String? replyKey;

  /// Вопросы шага-отметки (D89, [BlockQuestionsTarget.ask]); пусто — вход
  /// в блок.
  final List<String> ask;

  bool get afterReply => replyKey != null;

  /// Шаг-отметка «по кнопке» (D89).
  bool get isAsk => ask.isNotEmpty;

  /// Не похож на `turn_id` (uuid): черновик раунда и блока не путаются.
  /// У хода после ответа — свой ключ с отпечатком ответа: не затирает
  /// недописанные ответы входа из S8; «Повторить» того же ответа — тот же
  /// ключ идемпотентности, исправленный ответ — новый ход (ревью AG-0039).
  /// У отметки — свой ключ по её вопросам: не смешивается с входом в блок.
  @override
  String get draftKey => switch (replyKey) {
    final reply? => 'block-reply:$caseId:$blockId:$reply',
    null when isAsk => 'block-ask:$caseId:$blockId:${ask.join(',')}',
    null => 'block:$caseId:$blockId',
  };

  @override
  List<Object?> get props => [caseId, blockId, isRestart, replyKey, ask];
}
