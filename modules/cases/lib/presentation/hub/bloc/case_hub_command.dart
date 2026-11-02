part of 'case_hub_bloc.dart';

sealed class CaseHubCommand extends UiCommand {
  const CaseHubCommand();
}

/// S8 хода [turnId]: план или stop.
final class CaseHubOpenPlanCommand extends CaseHubCommand {
  const CaseHubOpenPlanCommand(this.turnId);

  final String turnId;
}

/// S5 дела — черновик или пустое поле (D72).
final class CaseHubOpenSituationCommand extends CaseHubCommand {
  const CaseHubOpenSituationCommand({
    required this.caseTitle,
    this.enforcementStatus,
  });

  final String caseTitle;

  /// Статус производства — чипсы S5 (D73).
  final EnforcementStatus? enforcementStatus;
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

final class CaseHubShowActionsCommand extends CaseHubCommand {
  const CaseHubShowActionsCommand(this.menu);

  final CaseActionsMenu menu;
}

final class CaseHubConfirmDeleteCommand extends CaseHubCommand {
  const CaseHubConfirmDeleteCommand(this.summary, this.details);

  final CaseSummary summary;
  final RemovalDetails details;
}

final class CaseHubConfirmArchiveCommand extends CaseHubCommand {
  const CaseHubConfirmArchiveCommand();
}

final class CaseHubOpenRenameCommand extends CaseHubCommand {
  const CaseHubOpenRenameCommand(this.summary);

  final CaseSummary summary;
}

final class CaseHubOpenSubmissionsCommand extends CaseHubCommand {
  const CaseHubOpenSubmissionsCommand({required this.caseTitle, this.turnId});

  final String caseTitle;
  final String? turnId;
}

/// S10 «Вся история» дела (AG-0033).
final class CaseHubOpenHistoryCommand extends CaseHubCommand {
  const CaseHubOpenHistoryCommand(this.caseTitle);

  final String caseTitle;
}

/// Итоги завершения и возврата (SPEC AG-0031 §4, Д-109).
enum CaseHubActionToast { archived, restored, archiveFailed, restoreFailed }

final class CaseHubActionToastCommand extends CaseHubCommand {
  const CaseHubActionToastCommand(this.toast, {this.retry});

  final CaseHubActionToast toast;

  /// «Повторить»; `null` — без действия.
  final CaseHubEvent? retry;
}
