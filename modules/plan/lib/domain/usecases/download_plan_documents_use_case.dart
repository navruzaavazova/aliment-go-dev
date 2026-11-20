import 'dart:typed_data';

import 'package:case_data/case_data.dart';
import 'package:common_base/services.dart';
import 'package:common_base/utils.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:plan/domain/entities/download_all_outcome.dart';
import 'package:plan/domain/entities/plan_screen_data.dart';

/// «Скачать все» (D56): документы рендерятся на бэкенде по одному,
/// последовательно, скачиваются в память и складываются в .zip, который
/// уходит в системный «Сохранить». На диск приложение ничего не пишет.
///
/// Документ, который не собрался (сеть, 5xx, `409`, `404`, `missing_fields`
/// от рендера), пропускается — остальные идут в архив. Номера в именах
/// файлов — по порядку в плане, с пропусками не сдвигаются.
///
/// Сохранённый архив — одно событие S10 со списком документов, попавших
/// в него (AG-0046, D80); отмена диалога и пустой архив — не событие.
class DownloadPlanDocumentsUseCase
    extends UseCase<DownloadAllOutcome, DownloadPlanDocumentsParams> {
  const DownloadPlanDocumentsUseCase({
    required this._documentRepository,
    required this._zipService,
    required this._fileSaveService,
    required this._reporter,
    required this._logger,
  });

  final DocumentRepository _documentRepository;
  final ZipService _zipService;
  final FileSaveService _fileSaveService;
  final PreparedDocumentsReporter _reporter;
  final Logger _logger;

  @override
  Future<DownloadAllOutcome> makeRequest(
    DownloadPlanDocumentsParams params,
  ) async {
    final entries = <ZipEntry>[];
    final included = <String>[];
    final failed = <PlanDocumentItem>[];

    for (final (index, document) in params.documents.indexed) {
      if (params.isCancelled()) return const DownloadAllCancelled();

      final bytes = await _fetch(params.caseId, document);
      if (bytes == null) {
        failed.add(document);
      } else {
        entries.add(
          ZipEntry(name: params.entryName(index, document.title), bytes: bytes),
        );
        included.add(document.templateId);
      }
    }

    if (params.isCancelled()) return const DownloadAllCancelled();
    if (entries.isEmpty) return const DownloadAllFailed();

    final FileSaveResult saved;
    try {
      saved = await _fileSaveService.save(
        bytes: _zipService.encode(entries),
        fileName: params.archiveName,
        mimeType: MimeTypes.zip,
      );
    } on FileSaveFailure catch (e) {
      _logger.warning('S8: архив не сохранился — ${e.message}');

      return const DownloadAllFailed();
    }

    if (saved == FileSaveResult.cancelled) return const DownloadAllCancelled();

    _reporter.report(
      caseId: params.caseId,
      templateIds: included,
      action: PreparedDocumentsAction.download,
    );

    return failed.isEmpty
        ? DownloadAllDone(entries.length)
        : DownloadAllPartial(
            saved: entries.length,
            attempted: params.documents.length,
            firstFailed: failed.first,
          );
  }

  /// Байты документа или `null`, если он не собрался. В лог — только
  /// `template_id` и тип сбоя: ни ссылок, ни содержимого (ПДн).
  Future<Uint8List?> _fetch(String caseId, PlanDocumentItem document) async {
    try {
      final rendered = await _documentRepository.render(
        caseId: caseId,
        templateId: document.templateId,
      );

      switch (rendered) {
        case RenderedDocumentReady(:final file):
          return await _documentRepository.download(file);
        case RenderedDocumentMissingFields():
          _logger.info('S8: ${document.templateId} — missing_fields');

          return null;
      }
    } on AppFailure catch (e) {
      _logger.info('S8: ${document.templateId} не собрался — ${e.runtimeType}');

      return null;
    }
  }
}

/// Что собрать в «Скачать все».
class DownloadPlanDocumentsParams {
  const DownloadPlanDocumentsParams({
    required this.caseId,
    required this.documents,
    required this.archiveName,
    required this.entryName,
    required this.isCancelled,
  });

  final String caseId;

  /// `DownloadBundle.ready` — в порядке плана.
  final List<PlanDocumentItem> documents;

  /// `Документы по алиментам {дата}.zip` — строка из словаря.
  final String archiveName;

  /// Имя файла в архиве по номеру и названию — `DownloadBundle.entryName`.
  final String Function(int index, String title) entryName;

  /// Экран закрыт — сборка брошена (D56): текущий запрос дорабатывает,
  /// его результат отбрасывается.
  final bool Function() isCancelled;
}
