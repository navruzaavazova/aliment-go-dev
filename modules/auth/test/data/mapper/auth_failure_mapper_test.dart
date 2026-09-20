import 'package:auth/data/mapper/auth_failure_mapper.dart';
import 'package:auth/domain/failures/auth_failure.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:network/network.dart';

void main() {
  ServerError error(String code, [Map<String, dynamic> extra = const {}]) =>
      ServerError(
        message: 'm',
        code: code,
        details: <String, dynamic>{'code': code, 'message': 'm', ...extra},
      );

  group('AuthFailureMapper — коды без чисел', () {
    for (final (String code, AuthFailure expected) in <(String, AuthFailure)>[
      ('invalid_credentials', const InvalidCredentialsFailure()),
      ('email_taken', const EmailTakenFailure()),
      ('code_expired', const CodeExpiredFailure()),
      ('mail_unavailable', const MailUnavailableFailure()),
    ]) {
      test('$code → ${expected.runtimeType}', () {
        expect(error(code).toAuthFailure(), expected);
      });
    }
  });

  group('AuthFailureMapper — коды с числами из ответа', () {
    test('email_not_verified + resend_after_sec', () {
      expect(
        error('email_not_verified', {'resend_after_sec': 60}).toAuthFailure(),
        const EmailNotVerifiedFailure(resendAfter: Duration(seconds: 60)),
      );
    });

    test('code_invalid + attempts_left', () {
      expect(
        error('code_invalid', {'attempts_left': 3}).toAuthFailure(),
        const CodeInvalidFailure(attemptsLeft: 3),
      );
    });

    test('code_locked + retry_after_sec', () {
      expect(
        error('code_locked', {'retry_after_sec': 900}).toAuthFailure(),
        const CodeLockedFailure(retryAfter: Duration(minutes: 15)),
      );
    });

    test('rate_limited + retry_after_sec', () {
      expect(
        error('rate_limited', {'retry_after_sec': 42}).toAuthFailure(),
        const RateLimitedFailure(retryAfter: Duration(seconds: 42)),
      );
    });

    test('дробное число — то же самое число, экран остаётся прежним', () {
      expect(
        error('code_locked', {'retry_after_sec': 900.0}).toAuthFailure(),
        const CodeLockedFailure(retryAfter: Duration(minutes: 15)),
      );
      expect(
        error('code_invalid', {'attempts_left': 3.0}).toAuthFailure(),
        const CodeInvalidFailure(attemptsLeft: 3),
      );
    });

    for (final code in <String>[
      'email_not_verified',
      'code_invalid',
      'code_locked',
      'rate_limited',
    ]) {
      test('$code без обязательного числа — null, ошибка остаётся общей', () {
        expect(error(code).toAuthFailure(), isNull);
      });

      test('$code с числом-строкой — null: чисел не выдумываем', () {
        expect(
          error(code, {
            'resend_after_sec': '60',
            'attempts_left': '3',
            'retry_after_sec': '42',
          }).toAuthFailure(),
          isNull,
        );
      });
    }
  });

  group('AuthFailureMapper — не ошибки входа', () {
    test('чужой код — null', () {
      expect(error('case_not_found').toAuthFailure(), isNull);
    });

    test('validation_error — null: экран покажет общий текст', () {
      expect(error('validation_error').toAuthFailure(), isNull);
    });

    test('ошибка без кода — null', () {
      expect(const ServerError(message: 'boom').toAuthFailure(), isNull);
    });
  });
}
