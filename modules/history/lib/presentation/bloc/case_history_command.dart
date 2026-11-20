part of 'case_history_bloc.dart';

sealed class CaseHistoryCommand extends UiCommand {
  const CaseHistoryCommand();
}

/// S8 в архиве — прежняя версия плана.
final class CaseHistoryOpenPlanVersionCommand extends CaseHistoryCommand {
  const CaseHistoryOpenPlanVersionCommand({
    required this.version,
    this.currentTurnId,
  });

  final int version;

  /// Ход текущей версии — «Открыть» и «К текущему плану»; `null` — её нет
  /// в журнале.
  final String? currentTurnId;
}

/// Текущая S8 по ходу.
final class CaseHistoryOpenCurrentPlanCommand extends CaseHistoryCommand {
  const CaseHistoryOpenCurrentPlanCommand(this.turnId);

  final String turnId;
}

/// S9 документа [templateId]: «в плане» или «из каталога» по [place].
final class CaseHistoryOpenDocumentCommand extends CaseHistoryCommand {
  const CaseHistoryOpenDocumentCommand({
    required this.templateId,
    required this.place,
  });

  final String templateId;
  final HistoryDocumentPlace place;
}

final class CaseHistoryOpenSubmissionsCommand extends CaseHistoryCommand {
  const CaseHistoryOpenSubmissionsCommand(this.caseTitle, {this.turnId});

  final String caseTitle;

  /// Ход текущей версии плана — выходы «в плане».
  final String? turnId;
}

final class CaseHistoryBackCommand extends CaseHistoryCommand {
  const CaseHistoryBackCommand();
}

final class CaseHistoryToCasesCommand extends CaseHistoryCommand {
  const CaseHistoryToCasesCommand();
}
