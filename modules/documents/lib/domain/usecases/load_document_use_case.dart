import 'dart:async';

import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:documents/domain/entities/document_outcome.dart';
import 'package:documents/domain/entities/document_passport.dart';
import 'package:documents/domain/entities/document_target.dart';
import 'package:reference/reference.dart';

/// Открытие S9 (D61): каталог (кэш) → дело и рендер параллельно.
///
/// - В каталоге `has_template: false` — [DocumentWaiting], рендер
///   не вызывается. `409 template_unavailable` рендера — тоже ожидание:
///   каталог устарел.
/// - Иначе — что ответил рендер: поля дозаполнения или собранный файл.
///   `Plan.missing_fields` не смотрим: он мог устареть. К полям — сайт
///   ГУФССП по `enforcement.region` дела (`FsspRegionSite`, D65): название
///   и адрес ГУФССП взыскатель вводит сам, бэкенд их не подставляет (D67).
/// - У собранного — подача по плану (`PlanSubmissions.latestSince`, D62):
///   не раньше дня плана; без `planCreatedAt` подачи нет.
/// - Документа нет в каталоге — `TemplateNotFoundFailure`: повторять нечего.
/// - Упали и дело, и рендер — наверх ошибка дела: `404` дела важнее.
class LoadDocumentUseCase extends UseCase<DocumentOutcome, DocumentTarget> {
  const LoadDocumentUseCase({
    required this._catalogRepository,
    required this._caseRepository,
    required this._documentRepository,
  });

  final CatalogRepository _catalogRepository;
  final CaseRepository _caseRepository;
  final DocumentRepository _documentRepository;

  @override
  Future<DocumentOutcome> makeRequest(DocumentTarget params) async {
    final templateId = params.templateId;
    final catalog = await _catalogRepository.get(ensureIds: {templateId});
    final item = catalog[templateId];
    if (item == null) {
      throw const TemplateNotFoundFailure(message: 'Template not in catalog');
    }

    if (!item.hasTemplate) {
      final caseEntity = await _caseRepository.getCase(caseId: params.caseId);

      return DocumentWaiting(
        _passport(item, caseEntity),
        item: item,
        caseTitle: caseEntity.displayTitle,
        isArchived: caseEntity.isArchived,
      );
    }

    final (caseEntity, rendered) = await _loadCaseAndRender(params);
    final passport = _passport(item, caseEntity);
    final caseTitle = caseEntity.displayTitle;
    final isArchived = caseEntity.isArchived;

    switch (rendered) {
      case null:
        return DocumentWaiting(
          passport,
          item: item,
          caseTitle: caseTitle,
          isArchived: isArchived,
        );
      case RenderedDocumentMissingFields(:final fields):
        return DocumentNeedsFields(
          passport,
          item: item,
          caseTitle: caseTitle,
          fields: fields,
          regionSite: FsspRegionSite.url(caseEntity.facts.enforcement?.region),
          isArchived: isArchived,
        );
      case RenderedDocumentReady(:final documentId, :final file):
        final submission = _planSubmission(params, caseEntity);

        return DocumentRendered(
          passport,
          item: item,
          caseTitle: caseTitle,
          file: DocumentFile(documentId: documentId, link: file),
          submission: submission,
          track: caseEntity.trackOf(submission?.id),
          isArchived: isArchived,
        );
    }
  }

  static Submission? _planSubmission(DocumentTarget target, Case caseEntity) {
    final planCreatedAt = target.planCreatedAt;
    if (planCreatedAt == null) return null;

    return PlanSubmissions.latestSince(
      caseEntity.facts.submissions,
      target.templateId,
      planCreatedAt,
    );
  }

  /// Дело и рендер параллельно; рендер `null` — `409 template_unavailable`.
  /// Упали оба — наверх ошибка дела.
  Future<(Case, RenderedDocument?)> _loadCaseAndRender(
    DocumentTarget target,
  ) async {
    Future<RenderedDocument?> render() async {
      try {
        return await _documentRepository.render(
          caseId: target.caseId,
          templateId: target.templateId,
        );
      } on TemplateUnavailableFailure {
        return null;
      }
    }

    // Оба запроса стартуют сразу; ждём оба, чтобы ошибка второго
    // не осталась необработанной.
    final caseLoad = _settle(_caseRepository.getCase(caseId: target.caseId));
    final renderLoad = _settle(render());
    final (caseEntity, caseError) = await caseLoad;
    final (rendered, renderError) = await renderLoad;

    return switch ((caseEntity, caseError ?? renderError)) {
      (_, final error?) => Error.throwWithStackTrace(
        error.error,
        error.stackTrace,
      ),
      (final caseEntity?, null) => (caseEntity, rendered),
      (null, null) => throw StateError('Case loaded without value'),
    };
  }

  /// Итог запроса без исключения: значение или ошибка со стеком.
  static Future<(T?, AsyncError?)> _settle<T>(Future<T> future) async {
    try {
      return (await future, null);
    } on AppFailure catch (failure, stackTrace) {
      return (null, AsyncError(failure, stackTrace));
    }
  }

  static DocumentPassport _passport(CatalogItem item, Case caseEntity) {
    final enforcement = caseEntity.facts.enforcement;
    final bailiffName = _nonBlank(enforcement?.bailiffName);
    final ospName = _nonBlank(enforcement?.osp?.name);

    return DocumentPassport(
      title: item.title,
      purpose: _nonBlank(item.purpose),
      addressee: bailiffName == null && ospName == null
          ? null
          : DocumentAddressee(bailiffName: bailiffName, ospName: ospName),
      howToSubmit: _nonBlank(item.howToSubmit),
      responseTerm: _nonBlank(item.responseTerm),
      whenToSubmit: _nonBlank(item.whenToSubmit),
    );
  }

  static String? _nonBlank(String? text) {
    final trimmed = text?.trim();

    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }
}
