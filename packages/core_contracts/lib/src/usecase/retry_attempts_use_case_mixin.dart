import 'dart:async';

import 'package:core_contracts/src/failures/app_failure.dart';
import 'package:core_contracts/src/result.dart';
import 'package:core_contracts/src/usecase/use_case.dart';

/// Повтор последнего вызова с лимитом попыток.
///
/// Считаются только [NetworkInfraFailure]: после [maxRetryAttemptsCount]
/// подряд возвращается [RetryMaxAttemptsFailure]. Обычный [call] сбрасывает счётчик.
mixin RetryAttemptsUseCaseMixin<T, P> on UseCase<T, P> {
  int maxRetryAttemptsCount = 3;
  int _failedRetryAttemptsCount = 0;
  P? _storedParams;
  bool _isRetry = false;

  @override
  FutureOr<Result<AppFailure, T>> call(P params) {
    _storedParams = params;
    if (!_isRetry) _failedRetryAttemptsCount = 0;

    return super.call(params);
  }

  FutureOr<Result<AppFailure, T>> retry() async {
    final params = _storedParams;
    if (params == null) {
      return const Result.failure(
        CustomFailure(message: 'retry() called before call()'),
      );
    }

    _isRetry = true;
    final Result<AppFailure, T> result;
    try {
      result = await call(params);
    } finally {
      // call() может пробросить чужое исключение — флаг не должен залипнуть.
      _isRetry = false;
    }

    return result.fold(onFailure: _onRetryFailure, onSuccess: Result.success);
  }

  Result<AppFailure, T> _onRetryFailure(AppFailure failure) {
    if (failure is NetworkInfraFailure) {
      _failedRetryAttemptsCount++;
      if (_failedRetryAttemptsCount >= maxRetryAttemptsCount) {
        return const Result.failure(RetryMaxAttemptsFailure());
      }
    }

    return Result.failure(failure);
  }
}
