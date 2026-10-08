import 'dart:typed_data';

import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:documents/domain/entities/document_outcome.dart';

/// Байты собранного .docx для «Скачать» и «Поделиться» — один раз за экран
/// (D61). Ссылка протухла по сроку или хранилище ответило `403` — новая
/// через `getDocumentFile`, без пересборки.
class FetchDocumentFileUseCase extends UseCase<Uint8List, DocumentFile> {
  const FetchDocumentFileUseCase({
    required this._documentRepository,
    required this._clock,
  });

  final DocumentRepository _documentRepository;
  final AppClock _clock;

  static const _forbidden = 403;

  @override
  Future<Uint8List> makeRequest(DocumentFile params) async {
    final link = params.link;
    if (!_clock.now().isBefore(link.expiresAt)) {
      return _downloadFresh(params.documentId);
    }

    try {
      return await _documentRepository.download(link);
    } on NetworkFailure catch (failure) {
      if (failure.statusCode != _forbidden) rethrow;

      return _downloadFresh(params.documentId);
    }
  }

  Future<Uint8List> _downloadFresh(String documentId) async =>
      _documentRepository.download(
        await _documentRepository.fileLink(documentId),
      );
}
