part of 'plan_bloc.dart';

sealed class PlanCommand extends UiCommand {
  const PlanCommand();
}

/// «Мои подачи» по делу [caseTitle] (AG-0023).
final class PlanOpenSubmissionsCommand extends PlanCommand {
  const PlanOpenSubmissionsCommand(this.caseTitle);

  final String caseTitle;
}

/// К делу S3: «Назад», ход без плана и стопа, `404`.
final class PlanOpenCaseCommand extends PlanCommand {
  const PlanOpenCaseCommand();
}

/// На S9 к документу [templateId]. Шаг — первый в плане, где документ
/// стоит; `null` — ни в одном.
final class PlanOpenDocumentCommand extends PlanCommand {
  const PlanOpenDocumentCommand(
    this.templateId, {
    this.stepNumber,
    this.stepTitle,
    this.deadline,
    this.planCreatedAt,
  });

  final String templateId;
  final int? stepNumber;
  final String? stepTitle;

  /// Срок шага и день плана — отметка подачи на S9 (AG-0022).
  final Deadline? deadline;
  final DateTime? planCreatedAt;
}

/// S5 поверх S8 по делу с прошлым текстом ситуации (D58): «Ситуация
/// изменилась», «Это не так» ([disputedAssumption]), «Изменить ответ».
final class PlanEditSituationCommand extends PlanCommand {
  const PlanEditSituationCommand({
    required this.caseTitle,
    required this.previousText,
    this.disputedAssumption,
  });

  final String caseTitle;
  final String? previousText;

  /// Допущение, которое опровергают, — `null` для остальных входов.
  final String? disputedAssumption;
}

/// «Как найти юриста» (⏳ Q40).
final class PlanFindLawyerCommand extends PlanCommand {
  const PlanFindLawyerCommand();
}

/// Sheet «Готово N из M»: в комплекте есть «НУЖНЫ ДАННЫЕ» (D56).
final class PlanShowIncompleteSheetCommand extends PlanCommand {
  const PlanShowIncompleteSheetCommand({
    required this.ready,
    required this.missing,
    required this.archiveName,
  });

  final int ready;

  /// Не войдут в архив — строки sheet.
  final List<PlanDocumentItem> missing;

  /// Для «Скачать готовые».
  final String archiveName;
}

/// Итог скачивания — тост над липкой панелью (D56). Отмена «Сохранить»
/// и уход с экрана тоста не дают.
sealed class PlanDownloadToastCommand extends PlanCommand {
  const PlanDownloadToastCommand();
}

/// Архив сохранён, собрались все.
final class PlanDownloadDoneToast extends PlanDownloadToastCommand {
  const PlanDownloadDoneToast(this.count);

  final int count;
}

/// Архив сохранён, [failed] — первый не собравшийся: «Открыть» ведёт к нему.
final class PlanDownloadPartialToast extends PlanDownloadToastCommand {
  const PlanDownloadPartialToast({
    required this.saved,
    required this.attempted,
    required this.failed,
  });

  final int saved;
  final int attempted;
  final PlanDocumentItem failed;
}

/// Не собралось ничего — «Повторить» запускает архив заново.
final class PlanDownloadFailedToast extends PlanDownloadToastCommand {
  const PlanDownloadFailedToast({required this.archiveName});

  final String archiveName;
}

/// Один документ сохранён.
final class PlanDocumentDownloadedToast extends PlanDownloadToastCommand {
  const PlanDocumentDownloadedToast();
}

/// Бэкенд ответил `missing_fields` — «Открыть» ведёт на S9 документа.
final class PlanDocumentMissingFieldsToast extends PlanDownloadToastCommand {
  const PlanDocumentMissingFieldsToast(this.templateId);

  final String templateId;
}

/// Один документ не скачался — «Повторить» качает его снова.
final class PlanDocumentDownloadFailedToast extends PlanDownloadToastCommand {
  const PlanDocumentDownloadFailedToast(this.templateId);

  final String templateId;
}
