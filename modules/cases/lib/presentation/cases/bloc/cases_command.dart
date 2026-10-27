part of 'cases_bloc.dart';

sealed class CasesCommand extends UiCommand {
  const CasesCommand();
}

final class CasesOpenCaseCommand extends CasesCommand {
  const CasesOpenCaseCommand(this.caseId);

  final String caseId;
}

/// «Идёт разбор» — ожидание S6 хода (Д-93).
final class CasesOpenTurnCommand extends CasesCommand {
  const CasesOpenTurnCommand({required this.caseId, required this.turnId});

  final String caseId;
  final String turnId;
}

final class CasesOpenPlanCommand extends CasesCommand {
  const CasesOpenPlanCommand({required this.caseId, required this.turnId});

  final String caseId;
  final String turnId;
}

final class CasesOpenComplaintCommand extends CasesCommand {
  const CasesOpenComplaintCommand(this.target);

  final ComplaintTarget target;
}

final class CasesOpenSituationCommand extends CasesCommand {
  const CasesOpenSituationCommand({
    required this.caseId,
    required this.caseTitle,
  });

  final String caseId;
  final String caseTitle;
}

final class CasesOpenIntakeCommand extends CasesCommand {
  const CasesOpenIntakeCommand();
}

final class CasesOpenLoginCommand extends CasesCommand {
  const CasesOpenLoginCommand();
}

/// Шит «Требуют действия»: все дела с поводом по приоритету.
final class CasesShowSheetCommand extends CasesCommand {
  const CasesShowSheetCommand(this.items);

  final List<NowItem> items;
}

enum CasesToast {
  /// «Новое дело» без сети.
  noConnection,

  /// «Новое дело»: сервер или хранилище.
  startFailed,
}

final class CasesToastCommand extends CasesCommand {
  const CasesToastCommand(this.toast);

  final CasesToast toast;
}

/// Список — из кэша (Д-104): тост с «Повторить». Без сети —
/// `neutral wifi_off`, при `5xx` — `error`.
final class CasesStaleToastCommand extends CasesCommand {
  const CasesStaleToastCommand(this.reason);

  final CasesStaleReason reason;
}
