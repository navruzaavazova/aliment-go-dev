import 'dart:typed_data';

import 'package:case_data/case_data.dart';
import 'package:common_base/services.dart';
import 'package:common_base/utils.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';

/// «Скачать .docx» — системный «Сохранить» (D56). Отмена — не ошибка,
/// сбой платформы — `FileSaveFailure`.
///
/// Сохранённый файл — событие S10 «Подготовлен документ «…»» через
/// [PreparedDocumentsReporter] (AG-0046, D80); отмена — не событие.
class SaveDocumentUseCase extends UseCase<FileSaveResult, SaveDocumentParams> {
  const SaveDocumentUseCase({
    required this._fileSaveService,
    required this._reporter,
  });

  final FileSaveService _fileSaveService;
  final PreparedDocumentsReporter _reporter;

  @override
  Future<FileSaveResult> makeRequest(SaveDocumentParams params) async {
    final saved = await _fileSaveService.save(
      bytes: params.file.bytes,
      fileName: params.file.fileName,
      mimeType: MimeTypes.docx,
    );
    if (saved == FileSaveResult.saved) {
      _reporter.report(
        caseId: params.caseId,
        templateIds: [params.templateId],
        action: PreparedDocumentsAction.download,
      );
    }

    return saved;
  }
}

/// Какой документ дела сохранить.
class SaveDocumentParams extends Equatable {
  const SaveDocumentParams({
    required this.caseId,
    required this.templateId,
    required this.file,
  });

  final String caseId;
  final String templateId;
  final DocumentBytes file;

  @override
  List<Object?> get props => [caseId, templateId, file];
}

/// Файл в памяти экрана: «Скачать» и «Поделиться» отдают одни байты.
class DocumentBytes extends Equatable {
  const DocumentBytes({required this.bytes, required this.fileName});

  final Uint8List bytes;
  final String fileName;

  @override
  List<Object?> get props => [bytes, fileName];

  /// В файле могут быть реквизиты: в лог — только размер.
  @override
  String toString() => 'DocumentBytes($fileName, ${bytes.length} B)';
}
