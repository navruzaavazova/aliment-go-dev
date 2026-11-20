import 'package:case_data/data/dto/case_event_page_response.dart';
import 'package:case_data/data/dto/documents_prepared_request.dart';
import 'package:case_data/data/history_urls.dart';
import 'package:network/network.dart';

/// Remote-вызовы истории (D72). Ошибки — `AppFailure` из
/// `NetworkErrorHandler` (D42).
abstract interface class HistoryRemoteDataSource {
  /// `GET` [HistoryUrls.events] — страница журнала дела.
  Future<CaseEventPageResponse> getEvents({
    required String caseId,
    String? cursor,
  });

  /// `POST` [HistoryUrls.preparedDocuments] — документы отданы
  /// пользователю (AG-0046); ответ `204` без тела.
  Future<void> markDocumentsPrepared({
    required String caseId,
    required DocumentsPreparedRequest request,
  });
}

class HistoryRemoteDataSourceImpl implements HistoryRemoteDataSource {
  const HistoryRemoteDataSourceImpl({required this._restClient});

  final RestClientService _restClient;

  static const _page = ObjectParser(CaseEventPageResponse.fromJson);

  @override
  Future<CaseEventPageResponse> getEvents({
    required String caseId,
    String? cursor,
  }) => _restClient.get(
    HistoryUrls.events(caseId),
    params: {'cursor': ?cursor},
    parser: _page,
  );

  @override
  Future<void> markDocumentsPrepared({
    required String caseId,
    required DocumentsPreparedRequest request,
  }) => _restClient.post<Object?>(
    HistoryUrls.preparedDocuments(caseId),
    body: request.toJson(),
  );
}
