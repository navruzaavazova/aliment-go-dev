import 'dart:async';

import 'package:core_contracts/core_contracts.dart';
import 'package:test/test.dart';

class _RetryUseCase extends UseCase<int, int>
    with RetryAttemptsUseCaseMixin<int, int> {
  _RetryUseCase();

  final List<int> receivedParams = [];
  FutureOr<int> Function(int params) request = (params) => params;

  @override
  FutureOr<int> makeRequest(int params) {
    receivedParams.add(params);

    return request(params);
  }
}

const _infra = NetworkInfraFailure(statusCode: 500);
const _noConnection = NoConnectionFailure();

int _throwInfra(int _) => throw _infra;

int _throwNoConnection(int _) => throw _noConnection;

int _throwState(int _) => throw StateError('boom');

void main() {
  group('RetryAttemptsUseCaseMixin', () {
    late _RetryUseCase useCase;

    setUp(() => useCase = _RetryUseCase());

    test('retry() до call() → CustomFailure', () async {
      final result = await useCase.retry();

      expect(
        result.fold(onFailure: (f) => f, onSuccess: (_) => null),
        isA<CustomFailure>(),
      );
      expect(useCase.receivedParams, isEmpty);
    });

    test('retry() повторяет вызов с сохранёнными параметрами', () async {
      await useCase(7);

      final result = await useCase.retry();

      expect(result, const Result<AppFailure, int>.success(7));
      expect(useCase.receivedParams, [7, 7]);
    });

    test(
      'NetworkInfraFailure: после maxRetryAttemptsCount → RetryMax',
      () async {
        useCase.request = _throwInfra;
        await useCase(1);

        final first = await useCase.retry();
        final second = await useCase.retry();
        final third = await useCase.retry();

        expect(first, const Result<AppFailure, int>.failure(_infra));
        expect(second, const Result<AppFailure, int>.failure(_infra));
        expect(
          third,
          const Result<AppFailure, int>.failure(RetryMaxAttemptsFailure()),
        );
      },
    );

    test('другие failures лимит не расходуют', () async {
      useCase.request = _throwNoConnection;
      await useCase(1);

      for (var i = 0; i < 5; i++) {
        final result = await useCase.retry();
        expect(result, const Result<AppFailure, int>.failure(_noConnection));
      }
    });

    test('обычный call() сбрасывает счётчик попыток', () async {
      useCase.request = _throwInfra;
      await useCase(1);
      await useCase.retry();
      await useCase.retry();

      await useCase(1);
      final afterReset = await useCase.retry();

      expect(afterReset, const Result<AppFailure, int>.failure(_infra));
    });

    test('лимит настраивается через maxRetryAttemptsCount', () async {
      useCase
        ..maxRetryAttemptsCount = 1
        ..request = _throwInfra;
      await useCase(1);

      final result = await useCase.retry();

      expect(
        result,
        const Result<AppFailure, int>.failure(RetryMaxAttemptsFailure()),
      );
    });
    test('чужое исключение в retry() не залипает флаг _isRetry', () async {
      useCase.request = _throwInfra;
      await useCase(1);
      await useCase.retry();
      await useCase.retry(); // счётчик = 2

      useCase.request = _throwState;
      await expectLater(
        Future<Result<AppFailure, int>>.sync(useCase.retry),
        throwsStateError,
      );

      // Если бы _isRetry залип, этот call() не сбросил бы счётчик
      // и retry() ниже вернул бы RetryMaxAttemptsFailure.
      useCase.request = _throwInfra;
      await useCase(1);
      final result = await useCase.retry();

      expect(result, const Result<AppFailure, int>.failure(_infra));
    });
  });
}
