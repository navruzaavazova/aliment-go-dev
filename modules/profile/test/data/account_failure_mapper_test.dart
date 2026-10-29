import 'package:flutter_test/flutter_test.dart';
import 'package:network/network.dart';
import 'package:profile/data/mapper/account_failure_mapper.dart';
import 'package:profile/domain/failures/account_failure.dart';

void main() {
  test('invalid_password — неверный пароль', () {
    const error = ServerError(message: 'x', code: 'invalid_password');

    expect(error.toAccountFailure(), const InvalidPasswordFailure());
  });

  test('rate_limited с retry_after_sec — пауза из ответа', () {
    const error = ServerError(
      message: 'x',
      code: 'rate_limited',
      details: {'retry_after_sec': 840},
    );

    expect(
      error.toAccountFailure(),
      const AccountRateLimitedFailure(retryAfter: Duration(seconds: 840)),
    );
  });

  test('rate_limited без числа и чужой код — не ошибка удаления', () {
    expect(
      const ServerError(message: 'x', code: 'rate_limited').toAccountFailure(),
      isNull,
    );
    expect(
      const ServerError(
        message: 'x',
        code: 'validation_error',
      ).toAccountFailure(),
      isNull,
    );
  });
}
