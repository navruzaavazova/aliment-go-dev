import 'dart:typed_data';

import 'package:case_data/data/data_source/documents_remote_data_source.dart';
import 'package:case_data/data/mapper/document_mapper.dart';
import 'package:case_data/data/mapper/field_validation_mapper.dart';
import 'package:case_data/domain/entities/facts_patch.dart';
import 'package:case_data/domain/entities/rendered_document.dart';
import 'package:case_data/domain/failures/case_not_found_failure.dart';
import 'package:case_data/domain/failures/document_not_found_failure.dart';
import 'package:case_data/domain/failures/document_not_ready_failure.dart';
import 'package:case_data/domain/failures/template_not_found_failure.dart';
import 'package:case_data/domain/failures/template_unavailable_failure.dart';
import 'package:case_data/domain/repository_interfaces/document_repository.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:network/network.dart';

/// Репозиторий документов. Разбирает `409 template_unavailable`, `404`
/// дела или шаблона, `422` с путями полей и ошибки новой ссылки;
/// остальное пробрасывается как есть (D42).
class DocumentRepositoryImpl implements DocumentRepository {
  const DocumentRepositoryImpl({
    required this._remoteDataSource,
    required this._fileDownloader,
  });

  final DocumentsRemoteDataSource _remoteDataSource;
  final FileDownloader _fileDownloader;

  static const _conflict = 409;
  static const _notFound = 404;
  static const _templateUnavailable = 'template_unavailable';
  static const _templateNotFound = 'template_not_found';
  static const _documentNotReady = 'document_not_ready';

  @override
  Future<RenderedDocument> render({
    required String caseId,
    required String templateId,
    FactsPatch transientFacts = const FactsPatch.empty(),
  }) async {
    try {
      final response = await _remoteDataSource.render(
        caseId: caseId,
        templateId: templateId,
        transientFacts: transientFacts.isEmpty ? null : transientFacts.value,
      );

      return response.toEntity();
    } on ServerFailure<ServerError> catch (failure) {
      final code = failure.model.code;
      final message = failure.model.message;

      if (failure.statusCode == _conflict && code == _templateUnavailable) {
        throw TemplateUnavailableFailure(message: message);
      }
      if (failure.statusCode == _notFound) {
        // `404` без кода — дело: так же отвечают `cases` и `turns`.
        throw code == _templateNotFound
            ? TemplateNotFoundFailure(message: message)
            : CaseNotFoundFailure(message: message);
      }

      throw failure.toFieldValidationFailure() ?? failure;
    }
  }

  @override
  Future<FileLink> fileLink(String documentId) async {
    try {
      final response = await _remoteDataSource.fileLink(documentId);

      return response.toEntity();
    } on ServerFailure<ServerError> catch (failure) {
      final message = failure.model.message;

      if (failure.statusCode == _conflict &&
          failure.model.code == _documentNotReady) {
        throw DocumentNotReadyFailure(message: message);
      }
      if (failure.statusCode == _notFound) {
        throw DocumentNotFoundFailure(message: message);
      }

      rethrow;
    }
  }

  @override
  Future<Uint8List> download(FileLink file) =>
      _fileDownloader.download(file.url);
}
