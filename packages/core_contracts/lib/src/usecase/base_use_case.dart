import 'dart:async';

import 'package:core_contracts/src/result.dart';
import 'package:meta/meta.dart';

/// Базовый use case: [makeRequest] возвращает данные или бросает,
/// [call] упаковывает исход в [Result], ошибку конвертирует [convertError].
abstract class BaseUseCase<T, P, F> {
  const BaseUseCase();

  FutureOr<Result<F, T>> call(P params) async {
    try {
      final result = await makeRequest(params);

      return Result.success(result);
    } catch (e, stackTrace) {
      return Result.failure(convertError(e, stackTrace));
    }
  }

  /// Конвертация исключения из [makeRequest] в ошибку [F].
  /// Может пробросить исключение дальше, если оно не подлежит конвертации.
  @protected
  F convertError(Object error, StackTrace stackTrace);

  @protected
  FutureOr<T> makeRequest(P params);
}
