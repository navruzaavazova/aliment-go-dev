part of 'turn_bloc.dart';

sealed class TurnCommand extends UiCommand {
  const TurnCommand();
}

/// Ход [turnId] закончился — на экран результата по [status]: `ready`
/// и `stop` — план S8, `need_info` — вопросы S7.
final class TurnOpenResultCommand extends TurnCommand {
  const TurnOpenResultCommand({required this.turnId, required this.status});

  final String turnId;
  final TurnStatus status;
}

/// На дело S3: отмена, «Ждать», «Вернуться к делу», системная «назад».
final class TurnOpenCaseCommand extends TurnCommand {
  const TurnOpenCaseCommand();
}

/// Тост «Нет сети» — остаёмся на экране, поллинг идёт.
final class TurnNoConnectionCommand extends TurnCommand {
  const TurnNoConnectionCommand();
}

/// Тост «Что-то пошло не так» — сервер не принял отмену или запуск хода.
final class TurnSomethingWentWrongCommand extends TurnCommand {
  const TurnSomethingWentWrongCommand();
}

/// Повтор хода, а дело завершили на другом устройстве (`409 case_archived`,
/// Д-112): тост и к делу — оно откроется только для чтения.
final class TurnCaseArchivedCommand extends TurnCommand {
  const TurnCaseArchivedCommand();
}
