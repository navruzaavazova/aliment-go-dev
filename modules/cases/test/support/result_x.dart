import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';

/// Развернуть [Result] в тесте: не тот исход — падение теста.
extension ResultX<F, V> on Result<F, V> {
  V successValue() =>
      fold(onSuccess: (value) => value, onFailure: (f) => fail('$f'));

  F failureValue() =>
      fold(onSuccess: (value) => fail('$value'), onFailure: (f) => f);
}
