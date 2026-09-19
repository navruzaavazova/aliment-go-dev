import 'package:meta/meta.dart';

/// Результат операции: либо значение [V], либо ошибка [F].
///
/// Заменяет `try..catch` на границах слоёв: функция возвращает
/// [Result.success] или [Result.failure], получатель разворачивает через [fold].
abstract interface class Result<F, V> {
  const factory Result.success(V value) = _SuccessResult<F, V>;

  const factory Result.failure(F failure) = _FailureResult<F, V>;

  TResult fold<TResult>({
    required TResult Function(F failure) onFailure,
    required TResult Function(V value) onSuccess,
  });
}

@immutable
class _SuccessResult<F, V> implements Result<F, V> {
  const _SuccessResult(this._value);

  final V _value;

  @override
  TResult fold<TResult>({
    required TResult Function(F failure) onFailure,
    required TResult Function(V value) onSuccess,
  }) => onSuccess(_value);

  @override
  bool operator ==(Object other) =>
      other is _SuccessResult<F, V> && _value == other._value;

  @override
  int get hashCode => Object.hash(runtimeType, _value);

  @override
  String toString() => 'Result.success($_value)';
}

@immutable
class _FailureResult<F, V> implements Result<F, V> {
  const _FailureResult(this._failure);

  final F _failure;

  @override
  TResult fold<TResult>({
    required TResult Function(F failure) onFailure,
    required TResult Function(V value) onSuccess,
  }) => onFailure(_failure);

  @override
  bool operator ==(Object other) =>
      other is _FailureResult<F, V> && _failure == other._failure;

  @override
  int get hashCode => Object.hash(runtimeType, _failure);

  @override
  String toString() => 'Result.failure($_failure)';
}
