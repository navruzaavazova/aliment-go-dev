part of 'document_bloc.dart';

sealed class DocumentCommand extends UiCommand {
  const DocumentCommand();
}

/// На S8. [changed] — факты сохранены или документ собран: S8 перечитывает
/// план без скелета.
final class DocumentCloseCommand extends DocumentCommand {
  const DocumentCloseCommand({required this.changed});

  final bool changed;
}

/// «Мои подачи» по делу [caseTitle] (AG-0023).
final class DocumentOpenSubmissionsCommand extends DocumentCommand {
  const DocumentOpenSubmissionsCommand(this.caseTitle);

  final String caseTitle;
}

/// Открыть форму отметки подачи документа [item] (AG-0022).
final class DocumentOpenMarkCommand extends DocumentCommand {
  const DocumentOpenMarkCommand({required this.target, required this.item});

  final DocumentTarget target;
  final CatalogItem item;
}

/// Тост над липкой панелью: сбой — с «Повторить», введённое
/// не сбрасывается; отметка подачи — итог.
sealed class DocumentToastCommand extends DocumentCommand {
  const DocumentToastCommand();
}

/// Подача отмечена; [dueDate] — «Ответ ждём до D», в сутках
/// ([isDecision], 157 УК) — «Решение ждём до D»; `null` — без срока
/// (SPEC AG-0023 §6.1).
final class DocumentMarkedToast extends DocumentToastCommand {
  const DocumentMarkedToast({this.dueDate, this.isDecision = false});

  final DateTime? dueDate;
  final bool isDecision;
}

/// Поля дела стали только для чтения (AG-0031) — очистить их ввод
/// на экране: текст живёт в контроллерах экрана, не в блоке.
final class DocumentFieldsResetCommand extends DocumentCommand {
  const DocumentFieldsResetCommand(this.fields);

  final Set<String> fields;
}

/// Дело завершили на другом устройстве — поля не сохранились (Д-112).
final class DocumentCaseArchivedToast extends DocumentToastCommand {
  const DocumentCaseArchivedToast();
}

/// Сборка не удалась: нет сети, 5xx.
final class DocumentBuildFailedToast extends DocumentToastCommand {
  const DocumentBuildFailedToast();
}

/// «Скачать» или «Поделиться» не удалось; «Повторить» — то же действие.
final class DocumentFileFailedToast extends DocumentToastCommand {
  const DocumentFileFailedToast(this.retry);

  final DocumentFileAction retry;
}

/// Что делали с файлом.
enum DocumentFileAction { download, share }
