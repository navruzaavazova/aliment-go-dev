import 'dart:ui';

import 'package:case_data/case_data.dart';
import 'package:common_base/services.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:documents/domain/usecases/save_document_use_case.dart';
import 'package:equatable/equatable.dart';

/// «Поделиться» — системный share sheet с тем же файлом (D61). Временный
/// файл удаляет экран при уходе (`ShareFileService.delete`). Сбой —
/// `ShareFailure`.
///
/// Шит закрылся без `ShareFailure` — событие S10 «Подготовлен документ
/// «…»» через [PreparedDocumentsReporter] (AG-0046, D80): `share` возвращает
/// управление только после закрытия шита; выбор получателя на Android
/// ненадёжен, поэтому засчитывается и закрытый без выбора шит.
class ShareDocumentUseCase extends UseCase<void, ShareDocumentParams> {
  const ShareDocumentUseCase({
    required this._shareFileService,
    required this._reporter,
  });

  final ShareFileService _shareFileService;
  final PreparedDocumentsReporter _reporter;

  @override
  Future<void> makeRequest(ShareDocumentParams params) async {
    await _shareFileService.share(
      bytes: params.file.bytes,
      fileName: params.file.fileName,
      origin: params.origin,
    );
    _reporter.report(
      caseId: params.caseId,
      templateIds: [params.templateId],
      action: PreparedDocumentsAction.share,
    );
  }
}

class ShareDocumentParams extends Equatable {
  const ShareDocumentParams({
    required this.caseId,
    required this.templateId,
    required this.file,
    this.origin,
  });

  final String caseId;
  final String templateId;
  final DocumentBytes file;

  /// Якорь поповера на iPad — кнопка «Поделиться».
  final Rect? origin;

  @override
  List<Object?> get props => [caseId, templateId, file, origin];
}
