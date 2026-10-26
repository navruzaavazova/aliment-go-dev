part of 'case_hub_bloc.dart';

sealed class CaseHubCommand extends UiCommand {
  const CaseHubCommand();
}

/// S8 хода [turnId]: план или stop.
final class CaseHubOpenPlanCommand extends CaseHubCommand {
  const CaseHubOpenPlanCommand(this.turnId);

  final String turnId;
}

/// S5 с прошлым текстом ситуации.
final class CaseHubOpenSituationCommand extends CaseHubCommand {
  const CaseHubOpenSituationCommand({
    required this.caseTitle,
    this.previousText,
  });

  final String caseTitle;
  final String? previousText;
}

/// S6 идущего хода [turnId].
final class CaseHubOpenTurnCommand extends CaseHubCommand {
  const CaseHubOpenTurnCommand(this.turnId);

  final String turnId;
}

final class CaseHubOpenIntakeCommand extends CaseHubCommand {
  const CaseHubOpenIntakeCommand();
}

final class CaseHubBackCommand extends CaseHubCommand {
  const CaseHubBackCommand();
}

final class CaseHubToCasesCommand extends CaseHubCommand {
  const CaseHubToCasesCommand();
}
