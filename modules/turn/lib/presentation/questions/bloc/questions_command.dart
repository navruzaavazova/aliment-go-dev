part of 'questions_bloc.dart';

sealed class QuestionsCommand extends UiCommand {
  const QuestionsCommand();
}

/// Ход с ответами принят (или у дела уже идёт ход) — на S6 к ходу [turnId].
final class QuestionsOpenTurnCommand extends QuestionsCommand {
  const QuestionsOpenTurnCommand(this.turnId);

  final String turnId;
}

/// «Продолжить» с ошибками — прокрутить к карточке [questionId], первой
/// с ошибкой (D66).
final class QuestionsScrollToCommand extends QuestionsCommand {
  const QuestionsScrollToCommand(this.questionId);

  final String questionId;
}

/// К делу S3: «Назад», ход больше не ждёт ответов, хода нет.
final class QuestionsOpenCaseCommand extends QuestionsCommand {
  const QuestionsOpenCaseCommand();
}

/// Назад на экран, с которого открыли вопросы блока (S8, D74): хода ещё
/// нет, черновик на месте.
final class QuestionsCloseCommand extends QuestionsCommand {
  const QuestionsCloseCommand();
}

/// Тост «Нет сети» — ответы на месте.
final class QuestionsNoConnectionCommand extends QuestionsCommand {
  const QuestionsNoConnectionCommand();
}

/// Тост «Что-то пошло не так» — сервер не принял ответы.
final class QuestionsSomethingWentWrongCommand extends QuestionsCommand {
  const QuestionsSomethingWentWrongCommand();
}

/// Дело завершили на другом устройстве (`409 case_archived`, Д-112):
/// тост и к делу — оно откроется только для чтения. Черновик ответов
/// остаётся.
final class QuestionsCaseArchivedCommand extends QuestionsCommand {
  const QuestionsCaseArchivedCommand();
}
