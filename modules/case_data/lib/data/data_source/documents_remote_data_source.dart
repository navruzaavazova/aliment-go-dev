import 'package:case_data/data/document_urls.dart';
import 'package:case_data/data/dto/document_response.dart';
import 'package:network/network.dart';

/// Remote-вызовы документов. Ошибки — `AppFailure` из `NetworkErrorHandler`
/// (D42).
abstract interface class DocumentsRemoteDataSource {
  /// `POST` [DocumentUrls.render] без тела: `transient_facts` не шлём
  /// до ответа на ⏳ Q9 (D56).
  Future<DocumentResponse> render({
    required String caseId,
    required String templateId,
  });
}

class DocumentsRemoteDataSourceImpl implements DocumentsRemoteDataSource {
  const DocumentsRemoteDataSourceImpl({required this._restClient});

  final RestClientService _restClient;

  static const _document = ObjectParser(DocumentResponse.fromJson);

  @override
  Future<DocumentResponse> render({
    required String caseId,
    required String templateId,
  }) => _restClient.post(
    DocumentUrls.render(caseId, templateId),
    parser: _document,
  );
}
