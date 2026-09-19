/// Граница try/catch сетевого слоя: всё, что вылетает из [tryCall],
/// уже является `AppFailure`.
abstract interface class NetworkErrorHandler {
  Future<T> tryCall<T>(Future<T> Function() call);
}
