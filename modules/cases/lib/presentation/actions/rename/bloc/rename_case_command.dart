part of 'rename_case_bloc.dart';

sealed class RenameCaseCommand extends UiCommand {
  const RenameCaseCommand();
}

/// Сохранено — закрыть шит с делом из ответа.
final class RenameCaseDoneCommand extends RenameCaseCommand {
  const RenameCaseDoneCommand(this.renamed);

  final Case renamed;
}

/// Сеть или `5xx` — тост «Повторить» с тем же действием (Д-109).
final class RenameCaseFailedCommand extends RenameCaseCommand {
  const RenameCaseFailedCommand({required this.retry});

  final RenameCaseEvent retry;
}

/// `409 case_archived` — тост Д-112 и закрыть.
final class RenameCaseArchivedCommand extends RenameCaseCommand {
  const RenameCaseArchivedCommand();
}
