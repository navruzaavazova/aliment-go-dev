import 'package:core_contracts/core_contracts.dart';
import 'package:test/test.dart';

void main() {
  group('Result', () {
    test('success: fold вызывает onSuccess', () {
      const Result<String, int> result = Result.success(42);

      final folded = result.fold(
        onFailure: (failure) => 'failure: $failure',
        onSuccess: (value) => 'success: $value',
      );

      expect(folded, 'success: 42');
    });

    test('failure: fold вызывает onFailure', () {
      const Result<String, int> result = Result.failure('boom');

      final folded = result.fold(
        onFailure: (failure) => 'failure: $failure',
        onSuccess: (value) => 'success: $value',
      );

      expect(folded, 'failure: boom');
    });

    test('равенство по значению', () {
      const Result<String, int> a = Result.success(1);
      const Result<String, int> b = Result.success(1);
      const Result<String, int> c = Result.success(2);
      const Result<String, int> d = Result.failure('1');

      expect(a, equals(b));
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(equals(c)));
      expect(a, isNot(equals(d)));
    });

    test('toString', () {
      const Result<String, int> success = Result.success(1);
      const Result<String, int> failure = Result.failure('x');

      expect(success.toString(), 'Result.success(1)');
      expect(failure.toString(), 'Result.failure(x)');
    });
  });
}
