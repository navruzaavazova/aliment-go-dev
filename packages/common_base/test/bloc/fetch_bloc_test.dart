// ignore_for_file: prefer_file_naming_conventions, avoid_public_fields, стабы блоков живут в файле теста
import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:common_base/bloc.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';

typedef _Fetch = FutureOr<Result<AppFailure, int>> Function();

class _TestFetchBloc extends FetchBloc<int, AppFailure> {
  _TestFetchBloc(this.onFetch);

  final _Fetch onFetch;
  int fetchCalls = 0;

  @override
  FutureOr<Result<AppFailure, int>> fetchData() {
    fetchCalls++;

    return onFetch();
  }
}

class _CustomRetryBloc extends _TestFetchBloc {
  _CustomRetryBloc(super.onFetch, this.onRetry);

  final _Fetch onRetry;
  int retryCalls = 0;

  @override
  FutureOr<Result<AppFailure, int>> retry() {
    retryCalls++;

    return onRetry();
  }
}

const _failure = NoConnectionFailure();
const _loading = LoadingFetchState<int, AppFailure>();
const _loaded = LoadedFetchState<int, AppFailure>(data: 1);
const _failed = FailureFetchState<int, AppFailure>(failure: _failure);

Result<AppFailure, int> _success() => const Result.success(1);

Result<AppFailure, int> _fail() => const Result.failure(_failure);

void main() {
  group('FetchBloc', () {
    test('начальное состояние — InitialFetchState', () {
      expect(
        _TestFetchBloc(_success).state,
        const InitialFetchState<int, AppFailure>(),
      );
    });

    blocTest<_TestFetchBloc, FetchState<int, AppFailure>>(
      'FetchData: loading → loaded',
      build: () => _TestFetchBloc(_success),
      act: (bloc) => bloc.add(const FetchDataFetchEvent()),
      expect: () => const [_loading, _loaded],
    );

    blocTest<_TestFetchBloc, FetchState<int, AppFailure>>(
      'FetchData: loading → failure',
      build: () => _TestFetchBloc(_fail),
      act: (bloc) => bloc.add(const FetchDataFetchEvent()),
      expect: () => const [_loading, _failed],
    );

    blocTest<_TestFetchBloc, FetchState<int, AppFailure>>(
      'Retry по умолчанию вызывает fetchData',
      build: () => _TestFetchBloc(_success),
      act: (bloc) => bloc.add(const RetryFetchEvent()),
      expect: () => const [_loading, _loaded],
      verify: (bloc) => expect(bloc.fetchCalls, 1),
    );

    blocTest<_CustomRetryBloc, FetchState<int, AppFailure>>(
      'Retry с переопределением вызывает retry, а не fetchData',
      build: () => _CustomRetryBloc(_fail, _success),
      act: (bloc) => bloc.add(const RetryFetchEvent()),
      expect: () => const [_loading, _loaded],
      verify: (bloc) {
        expect(bloc.retryCalls, 1);
        expect(bloc.fetchCalls, 0);
      },
    );

    blocTest<_TestFetchBloc, FetchState<int, AppFailure>>(
      'FetchData во время загрузки игнорируется',
      build: () {
        final completer = Completer<Result<AppFailure, int>>();

        return _TestFetchBloc(() {
          if (!completer.isCompleted) {
            Future<void>.delayed(
              const Duration(milliseconds: 20),
              () => completer.complete(_success()),
            );
          }

          return completer.future;
        });
      },
      act: (bloc) => bloc
        ..add(const FetchDataFetchEvent())
        ..add(const FetchDataFetchEvent()),
      wait: const Duration(milliseconds: 50),
      expect: () => const [_loading, _loaded],
      verify: (bloc) => expect(bloc.fetchCalls, 1),
    );
    blocTest<_TestFetchBloc, FetchState<int, AppFailure>>(
      'чужое исключение: спиннер снят, ошибка громкая',
      build: () => _TestFetchBloc(() => throw StateError('bug')),
      act: (bloc) => bloc.add(const FetchDataFetchEvent()),
      expect: () => const [_loading, InitialFetchState<int, AppFailure>()],
      errors: () => [isA<UnhandledFailure>()],
    );
  });
}
