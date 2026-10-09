part of 'document_bloc.dart';

sealed class DocumentEvent extends BaseEvent {
  const DocumentEvent();
}

/// Открыть документ: экран открыт или «Повторить» на ошибке открытия.
final class DocumentRequested extends DocumentEvent {
  const DocumentRequested();
}

/// Правка поля дозаполнения: [text] — сырой текст поля.
final class DocumentFieldChanged extends DocumentEvent {
  const DocumentFieldChanged({required this.field, required this.text});

  /// Путь в `facts`.
  final String field;
  final String text;

  @override
  List<Object?> get props => [field, text];

  /// Значение может быть реквизитом: в лог только путь.
  @override
  String toString() => 'DocumentFieldChanged($field)';
}

/// «Сформировать документ» и «Повторить» в тосте сборки.
final class DocumentBuildTapped extends DocumentEvent {
  const DocumentBuildTapped();
}

/// «Скачать .docx» и «Повторить» в тосте после неё.
final class DocumentDownloadTapped extends DocumentEvent {
  const DocumentDownloadTapped();
}

/// «Поделиться» и «Повторить» в тосте после неё. [origin] — якорь
/// поповера на iPad.
final class DocumentShareTapped extends DocumentEvent {
  const DocumentShareTapped({this.origin});

  final Rect? origin;

  @override
  List<Object?> get props => [origin];
}

/// «Отметить» в плашке S9-ready и «Отметить ещё раз» на S9-submitted.
final class DocumentMarkTapped extends DocumentEvent {
  const DocumentMarkTapped();
}

/// Форма отметки закрылась: [outcome] — что с подачей; `null` — «назад».
final class DocumentMarkFinished extends DocumentEvent {
  const DocumentMarkFinished(this.outcome);

  final MarkSubmissionOutcome? outcome;

  @override
  List<Object?> get props => [outcome];
}

/// «Назад» в шапке и системная «назад».
/// Плашка «Мои подачи» · «Открыть» на S9-submitted (AG-0023).
final class DocumentSubmissionsTapped extends DocumentEvent {
  const DocumentSubmissionsTapped();
}

/// С «Мои подачи» вернулись; [changed] — подачи меняли.
final class DocumentSubmissionsClosed extends DocumentEvent {
  const DocumentSubmissionsClosed({required this.changed});

  final bool changed;

  @override
  List<Object?> get props => [changed];
}

final class DocumentBackTapped extends DocumentEvent {
  const DocumentBackTapped();
}
