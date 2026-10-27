import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:documents/domain/entities/document_passport.dart';
import 'package:equatable/equatable.dart';
import 'package:reference/reference.dart';

/// Что показать на S9 после открытия: решают данные, а не экран (D61).
/// [item] — документ каталога: с ним открывается отметка подачи (AG-0022).
///
/// [caseTitle] — название дела: шапка S9 «из каталога» и «Мои подачи»
/// с S9-submitted (AG-0023).
sealed class DocumentOutcome extends Equatable {
  const DocumentOutcome(
    this.passport, {
    required this.item,
    required this.caseTitle,
    this.isArchived = false,
  });

  final DocumentPassport passport;
  final CatalogItem item;
  final String caseTitle;

  /// Дело завершено — S9 только для чтения (AG-0031, Д-111): собрать
  /// и скачать можно, отметить и дозаполнить дело — нет.
  final bool isArchived;

  @override
  List<Object?> get props => [passport, item, caseTitle, isArchived];
}

/// Шаблона нет: в каталоге `has_template: false` или рендер ответил `409`.
final class DocumentWaiting extends DocumentOutcome {
  const DocumentWaiting(
    super.passport, {
    required super.item,
    required super.caseTitle,
    super.isArchived,
  });
}

/// Бэкенд просит дозаполнить [fields] — у жалоб 2-го уровня среди них
/// всегда название и адрес ГУФССП (D67). [regionSite] — сайт ГУФССП по
/// региону дела для плашки `ufssp_instruction` (D65); `null` — региона
/// нет (дело до AG-0028), кнопки «Открыть сайт» не будет.
final class DocumentNeedsFields extends DocumentOutcome {
  const DocumentNeedsFields(
    super.passport, {
    required super.item,
    required super.caseTitle,
    required this.fields,
    this.regionSite,
    super.isArchived,
  });

  final List<MissingField> fields;
  final Uri? regionSite;

  @override
  List<Object?> get props => [
    passport,
    item,
    caseTitle,
    isArchived,
    fields,
    regionSite,
  ];
}

/// Документ собран: ссылка на файл. [submission] — подача по плану
/// (`PlanSubmissions.latestSince`, D62): есть — документ ПОДАН; [track] —
/// её срок с бэкенда: «Ответ до» (D63).
final class DocumentRendered extends DocumentOutcome {
  const DocumentRendered(
    super.passport, {
    required super.item,
    required super.caseTitle,
    required this.file,
    this.submission,
    this.track,
    super.isArchived,
  });

  final DocumentFile file;
  final Submission? submission;
  final SubmissionTrack? track;

  @override
  List<Object?> get props => [
    passport,
    item,
    caseTitle,
    isArchived,
    file,
    submission,
    track,
  ];
}

/// Собранный файл: [documentId] — для новой ссылки, когда [link] протухла.
class DocumentFile extends Equatable {
  const DocumentFile({required this.documentId, required this.link});

  final String documentId;
  final FileLink link;

  @override
  List<Object?> get props => [documentId, link];
}
