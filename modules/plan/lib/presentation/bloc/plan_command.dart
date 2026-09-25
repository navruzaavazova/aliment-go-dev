part of 'plan_bloc.dart';

sealed class PlanCommand extends UiCommand {
  const PlanCommand();
}

/// К делу S3: «Назад», ход без плана и стопа, `404`.
final class PlanOpenCaseCommand extends PlanCommand {
  const PlanOpenCaseCommand();
}

/// На S9 к документу [templateId].
final class PlanOpenDocumentCommand extends PlanCommand {
  const PlanOpenDocumentCommand(this.templateId);

  final String templateId;
}

/// «Изменить ответ» — S5 по делу с прошлым текстом ситуации.
final class PlanEditSituationCommand extends PlanCommand {
  const PlanEditSituationCommand({
    required this.caseTitle,
    required this.previousText,
  });

  final String caseTitle;
  final String? previousText;
}

/// «Как найти юриста» (⏳ Q40).
final class PlanFindLawyerCommand extends PlanCommand {
  const PlanFindLawyerCommand();
}
