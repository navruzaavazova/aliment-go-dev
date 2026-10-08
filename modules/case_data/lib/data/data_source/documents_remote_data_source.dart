import 'package:case_data/data/document_urls.dart';
import 'package:case_data/data/dto/document_response.dart';
import 'package:network/network.dart';

/// Remote-вызовы документов. Ошибки — `AppFailure` из `NetworkErrorHandler`
/// (D42).
abstract interface class DocumentsRemoteDataSource {
  /// `POST` [DocumentUrls.render]. [transientFacts] — реквизиты взыскателя
  /// только для этого рендера (merge-patch, D61): пусто или `null` — без
  /// тела, как у S8.
  Future<DocumentResponse> render({
    required String caseId,
    required String templateId,
    Map<String, Object?>? transientFacts,
  });

  /// `GET` [DocumentUrls.file] — новая ссылка на файл собранного документа.
  Future<FileLinkDto> fileLink(String documentId);
}

class DocumentsRemoteDataSourceImpl implements DocumentsRemoteDataSource {
  const DocumentsRemoteDataSourceImpl({required this._restClient});

  final RestClientService _restClient;

  static const _document = ObjectParser(DocumentResponse.fromJson);
  static const _fileLink = ObjectParser(FileLinkDto.fromJson);
  static const _transientFactsKey = 'transient_facts';

  @override
  Future<DocumentResponse> render({
    required String caseId,
    required String templateId,
    Map<String, Object?>? transientFacts,
  }) => _restClient.post(
    DocumentUrls.render(caseId, templateId),
    body: transientFacts == null || transientFacts.isEmpty
        ? null
        : {_transientFactsKey: transientFacts},
    parser: _document,
  );

  @override
  Future<FileLinkDto> fileLink(String documentId) =>
      _restClient.get(DocumentUrls.file(documentId), parser: _fileLink);
}
