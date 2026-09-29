import 'package:equatable/equatable.dart';

/// Итог рендера документа на бэкенде (D56).
sealed class RenderedDocument extends Equatable {
  const RenderedDocument();
}

/// Собран: ссылка на .docx.
final class RenderedDocumentReady extends RenderedDocument {
  const RenderedDocumentReady(this.file);

  final FileLink file;

  @override
  List<Object?> get props => [file];
}

/// Не хватает обязательных полей — файла нет. [paths] — пути в `facts`.
final class RenderedDocumentMissingFields extends RenderedDocument {
  const RenderedDocumentMissingFields(this.paths);

  final List<String> paths;

  @override
  List<Object?> get props => [paths];
}

/// Подписанная ссылка на файл. Живёт до [expiresAt]: скачивается сразу
/// и не хранится (architecture §7.9).
class FileLink extends Equatable {
  const FileLink({
    required this.url,
    required this.expiresAt,
    required this.fileName,
  });

  final String url;
  final DateTime expiresAt;

  /// Имя для «Сохранить», без ПДн.
  final String fileName;

  @override
  List<Object?> get props => [url, expiresAt, fileName];
}
