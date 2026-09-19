import 'dart:async';

/// Значение [tryFunc] или `null`, если она бросила.
T? tryOrNull<T>(T? Function() tryFunc, {void Function(Object e)? onError}) {
  try {
    return tryFunc();
  } catch (e) {
    onError?.call(e);

    return null;
  }
}

FutureOr<T?> tryOrNullAsync<T>(FutureOr<T?> Function() tryFunc) async {
  try {
    return await tryFunc();
  } catch (_) {
    return null;
  }
}

/// Значение [tryFunc], а если она бросила — значение [orFunc].
FutureOr<T> tryOrAsync<T>(
  FutureOr<T> Function() tryFunc,
  FutureOr<T> Function() orFunc,
) async {
  try {
    return await tryFunc();
  } catch (_) {
    return orFunc();
  }
}
