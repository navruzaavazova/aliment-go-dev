import 'package:equatable/equatable.dart';

/// Ввод хода (`Turn.input` контракта) — то, с чем ход был запущен.
///
/// Нужен для повтора: черновик S5 стёрт после `202`, и «Повторить» берёт
/// текст с сервера, а не из памяти экрана.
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

/// Ввод, который клиент этой версии повторить не может: ход с ответами
/// на вопросы (`answers`) или незнакомый вариант от бэкенда. S6 в этом
/// случае предлагает только «Вернуться к делу».
// TODO(AG-0014): вариант `answers` — вместе с S7.
class UnsupportedTurnInput extends TurnInput {
  const UnsupportedTurnInput();

  @override
  List<Object?> get props => [];
}
