import 'package:case_data/data/dto/document_response.dart';
import 'package:case_data/domain/entities/missing_field.dart';
import 'package:case_data/domain/entities/rendered_document.dart';
import 'package:core_contracts/core_contracts.dart';

/// `DocumentResponse` → [RenderedDocument]. Незнакомый статус или `ready`
/// без ссылки — [MapFailure]: скачивать нечего, это сбой документа.
extension DocumentMapper on DocumentResponse {
  RenderedDocument toEntity() => switch (status) {
    DocumentStatusDto.ready => RenderedDocumentReady(
      documentId: id,
      file:
          (file ??
                  (throw const MapFailure(
                    message: 'Ready document without file',
                  )))
              .toEntity(),
    ),
    DocumentStatusDto.missingFields => RenderedDocumentMissingFields([
      for (final field in missingFields) field.toEntity(),
    ]),
    DocumentStatusDto.unknown => throw const MapFailure(
      message: 'Unknown document status',
    ),
  };
}

extension MissingFieldMapper on MissingFieldDto {
  MissingField toEntity() => MissingField(
    field: field,
    label: label,
    hint: hint,
    isRequired: isRequired,
    kind: switch (kind) {
      MissingFieldKindDto.text => MissingFieldKind.text,
      MissingFieldKindDto.multiline => MissingFieldKind.multiline,
      MissingFieldKindDto.date => MissingFieldKind.date,
      MissingFieldKindDto.number => MissingFieldKind.number,
      MissingFieldKindDto.unknown => MissingFieldKind.unknown,
    },
    group: group,
    affectsParagraph: affectsParagraph,
    isTransient: isTransient,
    maxLength: maxLength,
    notice: switch (notice) {
      null => null,
      MissingFieldNoticeDto.ufsspInstruction =>
        MissingFieldNotice.ufsspInstruction,
      MissingFieldNoticeDto.documentOnly => MissingFieldNotice.documentOnly,
      MissingFieldNoticeDto.unknown => MissingFieldNotice.unknown,
    },
  );
}

extension FileLinkMapper on FileLinkDto {
  FileLink toEntity() =>
      FileLink(url: url, expiresAt: expiresAt, fileName: fileName);
}
