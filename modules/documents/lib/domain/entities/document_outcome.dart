import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:documents/domain/entities/document_passport.dart';
import 'package:equatable/equatable.dart';
import 'package:reference/reference.dart';

/// Что показать на S9 после открытия: решают данные, а не экран (D61).
/// [item] — документ каталога: с ним открывается отметка подачи (AG-0022).
sealed class DocumentOutcome extends Equatable {
  const DocumentOutcome(this.passport, {required this.item});

  final DocumentPassport passport;
  final CatalogItem item;

  @override
  List<Object?> get props => [passport, item];
}

/// Шаблона нет: в каталоге `has_template: false` или рендер ответил `409`.
final class DocumentWaiting extends DocumentOutcome {
  const DocumentWaiting(super.passport, {required super.item});
}

/// Бэкенд просит дозаполнить [fields].
final class DocumentNeedsFields extends DocumentOutcome {
  const DocumentNeedsFields(
    super.passport, {
    required super.item,
    required this.fields,
  });

  final List<MissingField> fields;

  @override
  List<Object?> get props => [passport, item, fields];
}

/// Документ собран: ссылка на файл. [submission] — подача по плану
/// (`PlanSubmissions.latestSince`, D62): есть — документ ПОДАН.
final class DocumentRendered extends DocumentOutcome {
  const DocumentRendered(
    super.passport, {
    required super.item,
    required this.file,
    this.submission,
  });

  final DocumentFile file;
  final Submission? submission;

  @override
  List<Object?> get props => [passport, item, file, submission];
}

/// Собранный файл: [documentId] — для новой ссылки, когда [link] протухла.
class DocumentFile extends Equatable {
  const DocumentFile({required this.documentId, required this.link});

  final String documentId;
  final FileLink link;

  @override
  List<Object?> get props => [documentId, link];
}
