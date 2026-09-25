import 'dart:io';

import 'package:case_data/data/data_source/turns_remote_data_source.dart';
import 'package:case_data/data/mapper/turn_input_mapper.dart';
import 'package:case_data/data/mapper/turn_mapper.dart';
import 'package:case_data/domain/entities/turn.dart';
import 'package:case_data/domain/entities/turn_input.dart';
import 'package:case_data/domain/entities/turn_snapshot.dart';
import 'package:case_data/domain/entities/turn_status.dart';
import 'package:case_data/domain/failures/turn_in_progress_failure.dart';
import 'package:case_data/domain/failures/turn_not_cancellable_failure.dart';
import 'package:case_data/domain/failures/turn_not_found_failure.dart';
import 'package:case_data/domain/repository_interfaces/turn_repository.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:network/network.dart';

/// Репозиторий хода. Разбирает коды, смысл которых одинаков для всех экранов:
/// `409 turn_in_progress` («иди поллить тот ход»), `409 turn_not_cancellable`
/// («ход закончился, веди на результат») и `404` хода или дела. Остальное
/// пробрасывается как есть (D42).
class TurnRepositoryImpl implements TurnRepository {
  const TurnRepositoryImpl({
    required this._remoteDataSource,
    required this._logger,
  });

  final TurnsRemoteDataSource _remoteDataSource;
  final Logger _logger;

  static const _conflict = 409;
  static const _notFound = 404;
  static const _turnInProgress = 'turn_in_progress';
  static const _turnNotCancellable = 'turn_not_cancellable';
  static const _turnIdKey = 'turn_id';
  static const _statusKey = 'status';

  @override
  Future<String> createTurn({
    required String caseId,
    required TurnInput input,
    required String idempotencyKey,
  }) async {
    final request = input.toRequest();

    try {
      final response = await _remoteDataSource.createTurn(
        caseId: caseId,
        request: request,
        idempotencyKey: idempotencyKey,
      );

      return response.turnId;
    } on ServerFailure<ServerError> catch (failure) {
      final turnId = failure.model.details[_turnIdKey];

      // 409 без кода или без `turn_id` — не «ход идёт», а сбой:
      // вести на поллинг нечего.
      if (failure.statusCode == _conflict &&
          failure.model.code == _turnInProgress &&
          turnId is String) {
        throw TurnInProgressFailure(turnId: turnId);
      }

      rethrow;
    }
  }

  @override
  Future<TurnSnapshot> getTurn({
    required String caseId,
    required String turnId,
  }) async {
    final response = await _guardNotFound(
      () => _remoteDataSource.getTurn(caseId: caseId, turnId: turnId),
    );

    return TurnSnapshot(
      turn: response.data.toEntity(logger: _logger),
      serverNow: _serverNow(response.header(HttpHeaders.dateHeader)),
    );
  }

  @override
  Future<Turn> cancelTurn({
    required String caseId,
    required String turnId,
  }) async {
    final response = await _guardNotFound(() async {
      try {
        return await _remoteDataSource.cancelTurn(
          caseId: caseId,
          turnId: turnId,
        );
      } on ServerFailure<ServerError> catch (failure) {
        if (failure.statusCode == _conflict &&
            failure.model.code == _turnNotCancellable) {
          // Статуса в `details` может не быть — тогда `unknown`,
          // и экран перечитывает ход, чтобы узнать, куда вести.
          throw TurnNotCancellableFailure(
            status: TurnStatus.fromWire(failure.model.details[_statusKey]),
          );
        }

        rethrow;
      }
    });

    return response.toEntity(logger: _logger);
  }

  /// `404` — и `turn_not_found`, и `case_not_found`: для клиента это одно
  /// и то же — хода нет, повторять нечего.
  Future<T> _guardNotFound<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on ServerFailure<ServerError> catch (failure) {
      if (failure.statusCode == _notFound) {
        throw TurnNotFoundFailure(message: failure.model.message);
      }

      rethrow;
    }
  }

  /// Серверное время из заголовка `Date`. Нет заголовка или он битый —
  /// часы устройства: экран потеряет точность порога, но не сломается.
  DateTime _serverNow(String? date) {
    if (date != null) {
      try {
        return HttpDate.parse(date).toUtc();
      } on HttpException catch (e, stackTrace) {
        _logger.warning(
          'Битый заголовок Date в ответе хода',
          error: e,
          stackTrace: stackTrace,
        );
      }
    } else {
      _logger.warning('Ответ хода без заголовка Date');
    }

    return DateTime.now().toUtc();
  }
}
