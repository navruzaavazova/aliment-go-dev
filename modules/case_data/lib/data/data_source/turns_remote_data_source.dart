import 'package:case_data/data/dto/create_turn_request.dart';
import 'package:case_data/data/dto/turn_accepted_response.dart';
import 'package:case_data/data/idempotency.dart';
import 'package:case_data/data/turn_urls.dart';
import 'package:network/network.dart';

/// Remote-вызовы хода. Ошибки — `AppFailure` из `NetworkErrorHandler`:
/// ответ с `detail.code` — `ServerFailure<ServerError>` при любом статусе,
/// кроме 401 (D42).
abstract interface class TurnsRemoteDataSource {
  /// `POST` [TurnUrls.turns] с ситуацией и `Idempotency-Key`.
  Future<TurnAcceptedResponse> createTurn({
    required String caseId,
    required CreateTurnRequest request,
    required String idempotencyKey,
  });
}

class TurnsRemoteDataSourceImpl implements TurnsRemoteDataSource {
  const TurnsRemoteDataSourceImpl({required this._restClient});

  final RestClientService _restClient;

  static const _accepted = ObjectParser(TurnAcceptedResponse.fromJson);

  @override
  Future<TurnAcceptedResponse> createTurn({
    required String caseId,
    required CreateTurnRequest request,
    required String idempotencyKey,
  }) => _restClient.post(
    TurnUrls.turns(caseId),
    body: request.toJson(),
    options: Options(headers: {idempotencyKeyHeader: idempotencyKey}),
    parser: _accepted,
  );
}
