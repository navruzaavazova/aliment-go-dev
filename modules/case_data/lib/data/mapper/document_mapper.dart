import 'package:case_data/data/dto/document_response.dart';
import 'package:case_data/domain/entities/rendered_document.dart';
import 'package:core_contracts/core_contracts.dart';

/// `DocumentResponse` → [RenderedDocument]. Незнакомый статус или `ready`
/// без ссылки — [MapFailure]: скачивать нечего, это сбой документа.
extension DocumentMapper on DocumentResponse {
  RenderedDocument toEntity() => switch (status) {
    DocumentStatusDto.ready => RenderedDocumentReady(
      (file ?? (throw const MapFailure(message: 'Ready document without file')))
          .toEntity(),
    ),
    DocumentStatusDto.missingFields => RenderedDocumentMissingFields(
      missingFields,
    ),
    DocumentStatusDto.unknown => throw const MapFailure(
      message: 'Unknown document status',
    ),
  };
}

extension FileLinkMapper on FileLinkDto {
  FileLink toEntity() =>
      FileLink(url: url, expiresAt: expiresAt, fileName: fileName);
}
