import 'dart:typed_data';

import 'package:common_base/services.dart';
import 'package:common_base/utils.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';

/// «Скачать .docx» — системный «Сохранить» (D56). Отмена — не ошибка,
/// сбой платформы — `FileSaveFailure`.
class SaveDocumentUseCase extends UseCase<FileSaveResult, DocumentBytes> {
  const SaveDocumentUseCase({required this._fileSaveService});

  final FileSaveService _fileSaveService;

  @override
  Future<FileSaveResult> makeRequest(DocumentBytes params) =>
      _fileSaveService.save(
        bytes: params.bytes,
        fileName: params.fileName,
        mimeType: MimeTypes.docx,
      );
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
