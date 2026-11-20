import 'package:case_data/data/data_source/history_remote_data_source.dart';
import 'package:case_data/data/dto/case_event_response.dart';
import 'package:case_data/data/dto/documents_prepared_request.dart';
import 'package:case_data/data/mapper/case_event_mapper.dart';
import 'package:case_data/domain/entities/case_history_item.dart';
import 'package:case_data/domain/entities/case_history_page.dart';
import 'package:case_data/domain/entities/prepared_documents_action.dart';
import 'package:case_data/domain/failures/case_not_found_failure.dart';
import 'package:case_data/domain/repository_interfaces/case_history_repository.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:network/network.dart';

/// Журнал дела S10 (D72). События разбираются по одному: незнакомый вид
/// и событие не по схеме пропускаются, страница остаётся (D15). В лог —
/// только `id` и вид события: в ходе — суть `gist` и ответы.
class CaseHistoryRepositoryImpl implements CaseHistoryRepository {
  const CaseHistoryRepositoryImpl({
    required this._remoteDataSource,
    required this._logger,
  });

  final HistoryRemoteDataSource _remoteDataSource;
  final Logger _logger;

  static const _notFound = 404;

  @override
  Future<CaseHistoryPage> getHistory({
    required String caseId,
    String? cursor,
  }) async {
    try {
      final page = await _remoteDataSource.getEvents(
        caseId: caseId,
        cursor: cursor,
      );

      return CaseHistoryPage(
        items: List.unmodifiable(page.items.map(_item).nonNulls),
        nextCursor: page.nextCursor,
      );
    } on ServerFailure<ServerError> catch (failure) {
      if (failure.statusCode != _notFound) rethrow;

      throw CaseNotFoundFailure(message: failure.model.message);
    }
  }

  @override
  Future<void> markDocumentsPrepared({
    required String caseId,
    required List<String> templateIds,
    required PreparedDocumentsAction action,
    required DateTime localDate,
  }) async {
    try {
      await _remoteDataSource.markDocumentsPrepared(
        caseId: caseId,
        request: DocumentsPreparedRequest(
          templateIds: templateIds,
          action: switch (action) {
            PreparedDocumentsAction.download =>
              DocumentsPreparedRequest.download,
            PreparedDocumentsAction.share => DocumentsPreparedRequest.share,
          },
          localDate: localDate,
        ),
      );
    } on ServerFailure<ServerError> catch (failure) {
      if (failure.statusCode != _notFound) rethrow;

      throw CaseNotFoundFailure(message: failure.model.message);
    }
  }

  CaseHistoryItem? _item(Object? json) {
    if (json is! Map<String, dynamic>) {
      _logger.warning('Событие журнала не объект — пропущено');

      return null;
    }

    try {
      final item = CaseEventResponse.fromJson(json).toEntity();
      if (item == null) {
        _logger.info(
          'Событие ${json['id']} (${json['kind']}) пропущено: вид незнаком',
        );
      }

      return item;
    } on Object catch (error) {
      _logger.warning(
        'Событие ${json['id']} (${json['kind']}) не по схеме — пропущено',
        error: error,
      );

      return null;
    }
  }
}
