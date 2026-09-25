import 'package:case_data/data/dto/create_turn_request.dart';
import 'package:case_data/data/dto/turn_accepted_response.dart';
import 'package:case_data/data/dto/turn_response.dart';
import 'package:case_data/data/idempotency.dart';
import 'package:case_data/data/turn_urls.dart';
import 'package:network/network.dart';

/// Remote-вызовы хода. Ошибки — `AppFailure` из `NetworkErrorHandler`:
/// ответ с `detail.code` — `ServerFailure<ServerError>` при любом статусе,
/// кроме 401 (D42).
abstract interface class TurnsRemoteDataSource {
  /// `POST` [TurnUrls.turns] с ситуацией или ответами и `Idempotency-Key`.
  Future<TurnAcceptedResponse> createTurn({
    required String caseId,
    required CreateTurnRequest request,
    required String idempotencyKey,
  });

  /// `GET` [TurnUrls.turn] — состояние хода вместе с заголовками ответа:
  /// порог «дольше обычного» на S6 считается по серверному `Date` (AG-0013).
  Future<RestResponse<TurnResponse>> getTurn({
    required String caseId,
    required String turnId,
  });

  /// `POST` [TurnUrls.cancel] — отменённый ход. Ключ идемпотентности не нужен:
  /// повтор отмены уже отменённого хода отдаёт `200` с тем же ходом.
  Future<TurnResponse> cancelTurn({
    required String caseId,
    required String turnId,
  });
}

class TurnsRemoteDataSourceImpl implements TurnsRemoteDataSource {
  const TurnsRemoteDataSourceImpl({required this._restClient});

  final RestClientService _restClient;

  static const _accepted = ObjectParser(TurnAcceptedResponse.fromJson);
  static const _turn = ObjectParser(TurnResponse.fromJson);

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

  @override
  Future<RestResponse<TurnResponse>> getTurn({
    required String caseId,
    required String turnId,
  }) => _restClient.getResponse(TurnUrls.turn(caseId, turnId), parser: _turn);

  @override
  Future<TurnResponse> cancelTurn({
    required String caseId,
    required String turnId,
  }) => _restClient.post(TurnUrls.cancel(caseId, turnId), parser: _turn);
}
