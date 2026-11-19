import 'package:case_data/case_data.dart';
import 'package:common_base/services.dart';
import 'package:common_base/utils.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:plan/domain/entities/download_all_outcome.dart';

/// Иконка `download` в строке S8 (D56): рендер на бэкенде → байты .docx
/// по ссылке → системный «Сохранить» с именем из `FileLink.file_name`.
///
/// Сохранённый файл — событие S10 «Подготовлен документ «…»» через
/// [PreparedDocumentsReporter] (AG-0046, D80); отмена диалога — не событие.
///
/// Сетевые сбои рендера и скачивания, `FileSaveFailure` — `AppFailure`
/// в `Result`.
class DownloadDocumentUseCase
    extends UseCase<DocumentDownloadOutcome, DownloadDocumentParams> {
  const DownloadDocumentUseCase({
    required this._documentRepository,
    required this._fileSaveService,
    required this._reporter,
  });

  final DocumentRepository _documentRepository;
  final FileSaveService _fileSaveService;
  final PreparedDocumentsReporter _reporter;

  @override
  Future<DocumentDownloadOutcome> makeRequest(
    DownloadDocumentParams params,
  ) async {
    final rendered = await _documentRepository.render(
      caseId: params.caseId,
      templateId: params.templateId,
    );

    switch (rendered) {
      case RenderedDocumentMissingFields():
        return DocumentDownloadOutcome.missingFields;
      case RenderedDocumentReady(:final file):
        final bytes = await _documentRepository.download(file);
        if (params.isCancelled()) return DocumentDownloadOutcome.cancelled;

        final saved = await _fileSaveService.save(
          bytes: bytes,
          fileName: file.fileName,
          mimeType: MimeTypes.docx,
        );

        if (saved != FileSaveResult.saved) {
          return DocumentDownloadOutcome.cancelled;
        }

        _reporter.report(
          caseId: params.caseId,
          templateIds: [params.templateId],
          action: PreparedDocumentsAction.download,
        );

        return DocumentDownloadOutcome.saved;
    }
  }
}

class DownloadDocumentParams {
  const DownloadDocumentParams({
    required this.caseId,
    required this.templateId,
    required this.isCancelled,
  });

  final String caseId;
  final String templateId;

  /// Экран закрыт — диалог «Сохранить» не открываем.
  final bool Function() isCancelled;
}
