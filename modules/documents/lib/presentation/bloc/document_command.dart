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

/// Тост над липкой панелью с «Повторить» — введённое не сбрасывается.
sealed class DocumentToastCommand extends DocumentCommand {
  const DocumentToastCommand();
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
