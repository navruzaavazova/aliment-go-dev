import 'dart:ui';

import 'package:common_base/services.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:documents/domain/usecases/save_document_use_case.dart';
import 'package:equatable/equatable.dart';

/// «Поделиться» — системный share sheet с тем же файлом (D61). Временный
/// файл удаляет экран при уходе (`ShareFileService.delete`). Сбой —
/// `ShareFailure`.
class ShareDocumentUseCase extends UseCase<void, ShareDocumentParams> {
  const ShareDocumentUseCase({required this._shareFileService});

  final ShareFileService _shareFileService;

  @override
  Future<void> makeRequest(ShareDocumentParams params) =>
      _shareFileService.share(
        bytes: params.file.bytes,
        fileName: params.file.fileName,
        origin: params.origin,
      );
}

class ShareDocumentParams extends Equatable {
  const ShareDocumentParams({required this.file, this.origin});

  final DocumentBytes file;

  /// Якорь поповера на iPad — кнопка «Поделиться».
  final Rect? origin;

  @override
  List<Object?> get props => [file, origin];
}
