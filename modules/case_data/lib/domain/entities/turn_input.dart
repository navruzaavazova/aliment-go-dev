import 'package:case_data/domain/entities/question_answer.dart';
import 'package:equatable/equatable.dart';

/// Ввод хода (`Turn.input` контракта) — то, с чем ход был запущен.
///
/// Нужен для повтора: черновики S5 и S7 стёрты после `202`, и «Повторить»
/// берёт ввод с сервера, а не из памяти экрана.
sealed class TurnInput extends Equatable {
  const TurnInput();
}

/// Ситуация своими словами — ход с S5.
class MessageTurnInput extends TurnInput {
  const MessageTurnInput(this.message);

  /// `x-pii`: в логи не пишется (D49, ⏳ Q22).
  final String message;

  @override
  List<Object?> get props => [message];
}

/// Ход с S5, чей текст бэкенд уже стёр (`message: null`): после итога
/// разбора или по TTL (D72). Повторить его нечем — «Повторить» ведёт к делу,
/// а там «Ситуация изменилась» открывает S5 с пустым полем.
class ErasedMessageTurnInput extends TurnInput {
  const ErasedMessageTurnInput();

  @override
  List<Object?> get props => [];
}

/// Ответы на вопросы последнего `need_info` — ход с S7, не больше 4 (D8).
class AnswersTurnInput extends TurnInput {
  const AnswersTurnInput(this.answers);

  final List<QuestionAnswer> answers;

  @override
  List<Object?> get props => [answers];
}

/// Ход спецблока [blockId] — S7 блока (D74): ответы только на вопросы
/// блока, не отвеченные в `facts`, от 0 до 6; пусто — всё уже отвечено.
class BlockTurnInput extends TurnInput {
  const BlockTurnInput({required this.blockId, required this.answers});

  final String blockId;
  final List<QuestionAnswer> answers;

  @override
  List<Object?> get props => [blockId, answers];
}

/// Ввод, который клиент этой версии повторить не может: незнакомый вариант
/// от бэкенда или ответ формы, которой клиент не отправляет (число, период).
/// S6 в этом случае предлагает только «Вернуться к делу»; запустить ход
/// с ним нельзя.
class UnsupportedTurnInput extends TurnInput {
  const UnsupportedTurnInput();

  @override
  List<Object?> get props => [];
}
