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

final class CasesOpenProfileCommand extends CasesCommand {
  const CasesOpenProfileCommand();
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

/// Шит «Действия с делом» (AG-0031).
final class CasesShowActionsCommand extends CasesCommand {
  const CasesShowActionsCommand(this.menu, {this.summary, this.draftStep});

  final CaseActionsMenu menu;
  final CaseSummary? summary;
  final IntakeProgress? draftStep;
}

/// Диалог удаления: дела — [summary], анкеты без дела — `null`.
final class CasesConfirmDeleteCommand extends CasesCommand {
  const CasesConfirmDeleteCommand(this.removal, this.details, {this.summary});

  final CaseRemoval removal;
  final RemovalDetails details;
  final CaseSummary? summary;
}

final class CasesConfirmArchiveCommand extends CasesCommand {
  const CasesConfirmArchiveCommand(this.caseId);

  final String caseId;
}

/// Шит «Название дела».
final class CasesOpenRenameCommand extends CasesCommand {
  const CasesOpenRenameCommand(this.summary);

  final CaseSummary summary;
}

/// `Toast neutral` «Дело удалено · Отменить», 5 с (SPEC §3).
final class CasesRemovalToastCommand extends CasesCommand {
  const CasesRemovalToastCommand(this.removal);

  final CaseRemoval removal;
}

/// Итоги действий с делом (SPEC AG-0031 §3–4, Д-109).
enum CasesActionToast {
  archived,
  restored,
  archiveFailed,
  restoreFailed,
  deleteFailed,
}

final class CasesActionToastCommand extends CasesCommand {
  const CasesActionToastCommand(this.toast, {this.retry});

  final CasesActionToast toast;

  /// «Повторить»; `null` — без действия.
  final CasesEvent? retry;
}
