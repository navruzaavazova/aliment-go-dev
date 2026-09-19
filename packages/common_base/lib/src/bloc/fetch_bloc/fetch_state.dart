part of 'fetch_bloc.dart';

sealed class FetchState<T, F> extends Equatable {
  const FetchState();

  bool get isLoading => this is LoadingFetchState<T, F>;

  @override
  List<Object?> get props => [];
}

final class InitialFetchState<T, F> extends FetchState<T, F> {
  const InitialFetchState();
}

final class LoadingFetchState<T, F> extends FetchState<T, F> {
  const LoadingFetchState();
}

final class LoadedFetchState<T, F> extends FetchState<T, F> {
  const LoadedFetchState({required this.data});

  final T data;

  @override
  List<Object?> get props => [data];
}

final class FailureFetchState<T, F> extends FetchState<T, F> {
  const FailureFetchState({required this.failure});

  final F failure;

  @override
  List<Object?> get props => [failure];
}
