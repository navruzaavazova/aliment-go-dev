part of 'plan_bloc.dart';

sealed class PlanCommand extends UiCommand {
  const PlanCommand();
}

/// «Мои подачи» по делу [caseTitle] (AG-0023).
final class PlanOpenSubmissionsCommand extends PlanCommand {
  const PlanOpenSubmissionsCommand(this.caseTitle);

  final String caseTitle;
}

/// «Сначала подать жалобы» (D83): экран прокручивает к основному шагу
/// [planNumber].
final class PlanScrollToStepCommand extends PlanCommand {
  const PlanScrollToStepCommand(this.planNumber);

  final int planNumber;
}

/// К делу S3: «Назад», ход без плана и стопа, `404`.
final class PlanOpenCaseCommand extends PlanCommand {
  const PlanOpenCaseCommand();
}

/// S8 в архиве: «Назад» — туда, откуда открыли (S10), без смены стека.
final class PlanCloseCommand extends PlanCommand {
  const PlanCloseCommand();
}

/// S8 в архиве: «Открыть» в баннере и «К текущему плану» — текущая S8
/// вместо этой.
final class PlanOpenCurrentCommand extends PlanCommand {
  const PlanOpenCurrentCommand(this.turnId);

  final String turnId;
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

/// «Пришёл ответ» при поданном документе (D73): правка подачи
/// [submission] документа [item] в S4.5b поверх S8.
final class PlanOpenSubmissionEditCommand extends PlanCommand {
  const PlanOpenSubmissionEditCommand({
    required this.submission,
    required this.item,
  });

  final Submission submission;
  final CatalogItem item;
}

/// S5 поверх S8 по делу (D58): «Ситуация изменилась», «Это не так»
/// ([disputedAssumption]), «Изменить ответ». Прошлого текста нет (D72).
final class PlanEditSituationCommand extends PlanCommand {
  const PlanEditSituationCommand({
    required this.caseTitle,
    this.disputedAssumption,
    this.enforcementStatus,
  });

  final String caseTitle;

  /// Статус производства — чипсы S5 (D73).
  final EnforcementStatus? enforcementStatus;

  /// Допущение, которое опровергают, — `null` для остальных входов.
  final String? disputedAssumption;
}

/// Смена статуса дела с S8 (D84): диалог смены статуса D73, «Сменить» —
/// анкета готового дела [caseTitle] на шаге 1 со статусом [status].
final class PlanSwitchStatusCommand extends PlanCommand {
  const PlanSwitchStatusCommand({
    required this.caseTitle,
    required this.status,
  });

  final String caseTitle;
  final EnforcementStatus status;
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

/// Вопросы спецблока [blockId] на S7 поверх S8 (D74); [isRestart] —
/// «Пройти заново»: все вопросы с прежними ответами; [ask] — кнопка
/// шага-отметки (D89).
final class PlanOpenBlockCommand extends PlanCommand {
  const PlanOpenBlockCommand(
    this.blockId, {
    this.isRestart = false,
    this.ask = const [],
  });

  final String blockId;
  final bool isRestart;
  final List<String> ask;
}

/// Ответ по шагу блока [blockId] появился или изменился (AG-0039, П8): ход
/// блока `{block_id, answers: []}` через S7 блока поверх S8. [replyKey] —
/// отпечаток ответа для ключа идемпотентности.
final class PlanUpdateBlockCommand extends PlanCommand {
  const PlanUpdateBlockCommand({required this.blockId, required this.replyKey});

  final String blockId;
  final String replyKey;
}

/// Шит «Что ещё можно сделать» (AG-0051, D85): строки [items] — не начатые,
/// затем закрытые блоки. Выбранная строка возвращается [PlanBlockTapped].
final class PlanShowBlocksCommand extends PlanCommand {
  const PlanShowBlocksCommand(this.items);

  final List<PlanBlockItem> items;
}

/// «Перейти к блоку» блока в плане — прокрутить к шапке раздела [blockId];
/// раздел уже раскрыт состоянием (AG-0044).
final class PlanScrollToBlockCommand extends PlanCommand {
  const PlanScrollToBlockCommand(this.blockId);

  final String blockId;
}
