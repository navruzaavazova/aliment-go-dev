part of 'questions_bloc.dart';

sealed class QuestionsCommand extends UiCommand {
  const QuestionsCommand();
}

/// Ход с ответами принят (или у дела уже идёт ход) — на S6 к ходу [turnId].
final class QuestionsOpenTurnCommand extends QuestionsCommand {
  const QuestionsOpenTurnCommand(this.turnId);

  final String turnId;
}

/// К делу S3: «Назад», ход больше не ждёт ответов, хода нет.
final class QuestionsOpenCaseCommand extends QuestionsCommand {
  const QuestionsOpenCaseCommand();
}

/// Тост «Нет сети» — ответы на месте.
final class QuestionsNoConnectionCommand extends QuestionsCommand {
  const QuestionsNoConnectionCommand();
}

/// Тост «Что-то пошло не так» — сервер не принял ответы.
final class QuestionsSomethingWentWrongCommand extends QuestionsCommand {
  const QuestionsSomethingWentWrongCommand();
}
