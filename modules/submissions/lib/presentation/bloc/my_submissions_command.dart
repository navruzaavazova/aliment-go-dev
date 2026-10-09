part of 'my_submissions_bloc.dart';

sealed class MySubmissionsCommand extends UiCommand {
  const MySubmissionsCommand();
}

/// S9 документа-выхода [templateId]: [step] — «в плане», `null` — «из
/// каталога».
final class MySubmissionsOpenExitCommand extends MySubmissionsCommand {
  const MySubmissionsOpenExitCommand(this.templateId, {this.step});

  final String templateId;
  final ExitStep? step;
}

/// Форма правки подачи.
final class MySubmissionsOpenEditCommand extends MySubmissionsCommand {
  const MySubmissionsOpenEditCommand(this.request);

  final SubmissionEditRequest request;
}

/// «Отметить подачу» — каталог S4.5a, затем форма.
final class MySubmissionsOpenMarkCommand extends MySubmissionsCommand {
  const MySubmissionsOpenMarkCommand(this.caseId);

  final String caseId;
}

final class MySubmissionsDeletedToast extends MySubmissionsCommand {
  const MySubmissionsDeletedToast();
}

final class MySubmissionsGoneToast extends MySubmissionsCommand {
  const MySubmissionsGoneToast();
}

/// Закрыть экран; [changed] — открывшему перечитать план.
final class MySubmissionsCloseCommand extends MySubmissionsCommand {
  const MySubmissionsCloseCommand({required this.changed});

  final bool changed;
}

final class MySubmissionsToCasesCommand extends MySubmissionsCommand {
  const MySubmissionsToCasesCommand();
}
