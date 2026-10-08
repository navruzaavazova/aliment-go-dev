import 'package:case_data/case_data.dart';
import 'package:documents/domain/entities/document_passport.dart';
import 'package:equatable/equatable.dart';

/// Что показать на S9 после открытия: решают данные, а не экран (D61).
sealed class DocumentOutcome extends Equatable {
  const DocumentOutcome(this.passport);

  final DocumentPassport passport;

  @override
  List<Object?> get props => [passport];
}

/// Шаблона нет: в каталоге `has_template: false` или рендер ответил `409`.
final class DocumentWaiting extends DocumentOutcome {
  const DocumentWaiting(super.passport);
}

/// Бэкенд просит дозаполнить [fields].
final class DocumentNeedsFields extends DocumentOutcome {
  const DocumentNeedsFields(super.passport, {required this.fields});

  final List<MissingField> fields;

  @override
  List<Object?> get props => [passport, fields];
}

/// Документ собран: ссылка на файл.
final class DocumentRendered extends DocumentOutcome {
  const DocumentRendered(super.passport, {required this.file});

  final DocumentFile file;

  @override
  List<Object?> get props => [passport, file];
}

/// Собранный файл: [documentId] — для новой ссылки, когда [link] протухла.
class DocumentFile extends Equatable {
  const DocumentFile({required this.documentId, required this.link});

  final String documentId;
  final FileLink link;

  @override
  List<Object?> get props => [documentId, link];
}
