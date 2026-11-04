import 'package:flutter/widgets.dart';

/// Выходы с S7. [openTurn] и [openCase] заменяют экран вопросов в стеке:
/// к ответам на раунд, который уже ушёл, не возвращаются.
abstract interface class QuestionsRouter {
  /// На S6 к ходу [turnId]: ответы приняты или у дела уже идёт ход.
  void openTurn(BuildContext context, {required String turnId});

  /// К делу S3: «Назад», ход больше не ждёт ответов, «Вернуться к делу».
  void openCase(BuildContext context);

  /// Вопросы спецблока, открытые поверх S8 (D74): «Назад» — снять S7,
  /// под ним S8.
  void back(BuildContext context);
}
