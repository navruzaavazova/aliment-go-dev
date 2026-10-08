import 'package:case_data/domain/entities/missing_field.dart';
import 'package:equatable/equatable.dart';

/// Итог рендера документа на бэкенде (D56).
sealed class RenderedDocument extends Equatable {
  const RenderedDocument();
}

/// Собран: ссылка на .docx. [documentId] — для новой ссылки, когда эта
/// протухла (`getDocumentFile`, D61).
final class RenderedDocumentReady extends RenderedDocument {
  const RenderedDocumentReady({required this.documentId, required this.file});

  final String documentId;
  final FileLink file;

  @override
  List<Object?> get props => [documentId, file];
}

/// Не хватает обязательных полей — файла нет. [fields] — поля
/// дозаполнения S9 в порядке шаблона, вместе с необязательными (D61).
final class RenderedDocumentMissingFields extends RenderedDocument {
  RenderedDocumentMissingFields(List<MissingField> fields)
    : fields = List.unmodifiable(fields);

  final List<MissingField> fields;

  @override
  List<Object?> get props => [fields];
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
