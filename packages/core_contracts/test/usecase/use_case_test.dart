import 'dart:async';

import 'package:core_contracts/core_contracts.dart';
import 'package:test/test.dart';

class _TestUseCase extends UseCase<int, int> {
  const _TestUseCase(this._request);

  final FutureOr<int> Function(int params) _request;

  @override
  FutureOr<int> makeRequest(int params) => _request(params);
}

void main() {
  group('UseCase', () {
    test('успех → Result.success', () async {
      const useCase = _TestUseCase(_double);

      final result = await useCase(21);

      expect(result, const Result<AppFailure, int>.success(42));
    });

    test('асинхронный makeRequest → Result.success', () async {
      const useCase = _TestUseCase(_doubleAsync);

      final result = await useCase(2);

      expect(result, const Result<AppFailure, int>.success(4));
    });

    test('брошенный AppFailure → Result.failure с тем же объектом', () async {
      const failure = NoConnectionFailure();
      const useCase = _TestUseCase(_throwNoConnection);

      final result = await useCase(1);

      expect(result, const Result<AppFailure, int>.failure(failure));
    });

    test('чужое исключение пробрасывается наружу', () async {
      const useCase = _TestUseCase(_throwFormat);

      await expectLater(
        Future<Result<AppFailure, int>>.sync(() => useCase(1)),
        throwsA(isA<FormatException>()),
      );
    });
  });
}

int _double(int params) => params * 2;

Future<int> _doubleAsync(int params) async => params * 2;

int _throwNoConnection(int _) => throw const NoConnectionFailure();

int _throwFormat(int _) => throw const FormatException('bad');
