import 'dart:async';

import 'package:common_base/src/bloc/base_bloc.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meta/meta.dart';

part 'fetch_event.dart';
part 'fetch_state.dart';

/// Блок «загрузить и показать»: реализуй [fetchData], остальное готово.
/// Если повторная загрузка после ошибки отличается — переопредели [retry].
abstract class FetchBloc<SuccessT, FailureT>
    extends BaseBloc<FetchEvent, FetchState<SuccessT, FailureT>> {
  FetchBloc([FetchState<SuccessT, FailureT>? initialState])
    : super(initialState ?? InitialFetchState<SuccessT, FailureT>()) {
    on<FetchEvent>(_onFetchEvent);
  }

  @protected
  // ignore: avoid_public_bloc_methods, хук для наследников, не для вызова снаружи
  FutureOr<Result<FailureT, SuccessT>> fetchData();

  @protected
  // ignore: avoid_public_bloc_methods, хук для наследников, не для вызова снаружи
  FutureOr<Result<FailureT, SuccessT>> retry() => fetchData();

  Future<void> _onFetchEvent(
    FetchEvent event,
    Emitter<FetchState<SuccessT, FailureT>> emit,
  ) => switch (event) {
    FetchDataFetchEvent() => _executeLoadFlow(fetchData, emit),
    RetryFetchEvent() => _executeLoadFlow(retry, emit),
  };

  Future<void> _executeLoadFlow(
    FutureOr<Result<FailureT, SuccessT>> Function() fetchCallback,
    Emitter<FetchState<SuccessT, FailureT>> emit,
  ) async {
    if (state.isLoading) return;

    final stateBeforeLoading = state;
    emit(LoadingFetchState<SuccessT, FailureT>());

    final Result<FailureT, SuccessT> result;
    try {
      result = await fetchCallback();
    } catch (_) {
      // Чужое исключение — баг: снимаем спиннер, но не глушим —
      // ошибка уйдёт в BaseBloc.onError.
      emit(stateBeforeLoading);
      rethrow;
    }

    emit(
      result.fold<FetchState<SuccessT, FailureT>>(
        onFailure: (failure) => FailureFetchState(failure: failure),
        onSuccess: (data) => LoadedFetchState(data: data),
      ),
    );
  }
}
