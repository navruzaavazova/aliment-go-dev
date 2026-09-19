import 'package:network/network.dart';
import 'package:test/test.dart';

void main() {
  group('ServerError.tryParse', () {
    test('detail-строка', () {
      expect(
        ServerError.tryParse({'detail': 'Not found'}),
        const ServerError(message: 'Not found'),
      );
    });

    test('detail-список ошибок валидации', () {
      final error = ServerError.tryParse({
        'detail': [
          {
            'loc': ['body', 'name'],
            'msg': 'field required',
            'type': 'value_error.missing',
          },
          {
            'loc': ['query', 'limit'],
            'msg': 'too big',
            'type': 'value_error',
          },
        ],
      });

      expect(error?.message, 'field required');
      expect(error?.validationErrors, hasLength(2));
      expect(error?.validationErrors.last.loc, ['query', 'limit']);
    });

    test('ошибка валидации без полей — пустые значения, не исключение', () {
      final error = ServerError.tryParse({
        'detail': [<String, dynamic>{}],
      });

      expect(
        error,
        const ServerError(
          message: '',
          validationErrors: [ValidationError(loc: [], msg: '', type: '')],
        ),
      );
    });

    group('detail-объект', () {
      test('code и message — общие поля, всё остальное в details', () {
        final error = ServerError.tryParse({
          'detail': {
            'code': 'otp_invalid',
            'message': 'Invalid code',
            'attempts_left': 2,
          },
        });

        expect(
          error,
          const ServerError(
            message: 'Invalid code',
            code: 'otp_invalid',
            details: {
              'code': 'otp_invalid',
              'message': 'Invalid code',
              'attempts_left': 2,
            },
          ),
        );
        expect(error?.validationErrors, isEmpty);
      });

      test('без code и message — пустые значения, объект сохранён', () {
        final error = ServerError.tryParse({
          'detail': {'retry_after_sec': 45},
        });

        expect(error?.message, '');
        expect(error?.code, isNull);
        expect(error?.details, {'retry_after_sec': 45});
      });

      test('code и message не строки — игнорируются, не падают', () {
        final error = ServerError.tryParse({
          'detail': {'code': 42, 'message': <Object?>[]},
        });

        expect(error?.message, '');
        expect(error?.code, isNull);
      });

      test('details нельзя изменить снаружи', () {
        final error = ServerError.tryParse({
          'detail': {'code': 'otp_expired'},
        });

        expect(() => error?.details['code'] = 'x', throwsUnsupportedError);
      });

      test('пустой объект → null', () {
        expect(ServerError.tryParse({'detail': <String, dynamic>{}}), isNull);
      });
    });

    test('неизвестные форматы → null', () {
      expect(ServerError.tryParse(null), isNull);
      expect(ServerError.tryParse('plain text'), isNull);
      expect(ServerError.tryParse(<String, dynamic>{}), isNull);
      expect(ServerError.tryParse({'detail': 42}), isNull);
      expect(ServerError.tryParse({'detail': <Object?>[]}), isNull);
      expect(
        ServerError.tryParse({
          'detail': <Object?>['a', 1],
        }),
        isNull,
      );
      expect(ServerError.tryParse({'error': 'x'}), isNull);
    });
  });
}
