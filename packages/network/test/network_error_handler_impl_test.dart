import 'package:core_contracts/core_contracts.dart';
import 'package:network/network.dart';
import 'package:test/test.dart';

class _RecordingLogger implements Logger {
  final List<String> warnings = [];

  @override
  void warning(String message, {Object? error, StackTrace? stackTrace}) =>
      warnings.add(message);

  @override
  void debug(String message) {}

  @override
  void info(String message) {}

  @override
  void error(Object error, StackTrace stackTrace, {String? message}) {}
}

void main() {
  final logger = _RecordingLogger();
  final handler = NetworkErrorHandlerImpl(logger);
  final requestOptions = RequestOptions(path: '/test');

  Response<dynamic> response(int statusCode, [Object? data]) => Response(
    requestOptions: requestOptions,
    statusCode: statusCode,
    data: data,
  );

  DioException dioException(
    DioExceptionType type, {
    Response<dynamic>? response,
  }) => DioException(
    requestOptions: requestOptions,
    type: type,
    response: response,
  );

  Future<AppFailure> failureOf(Object error) async {
    try {
      // ignore: only_throw_errors, тест намеренно бросает произвольный Object
      await handler.tryCall<void>(() async => throw error);
    } on AppFailure catch (failure) {
      return failure;
    }
    throw StateError('AppFailure expected');
  }

  setUp(logger.warnings.clear);

  test('успешный вызов возвращает значение', () async {
    expect(await handler.tryCall(() async => 42), 42);
    expect(logger.warnings, isEmpty);
  });

  group('DioException', () {
    for (final type in [
      DioExceptionType.connectionError,
      DioExceptionType.connectionTimeout,
      DioExceptionType.sendTimeout,
      DioExceptionType.receiveTimeout,
    ]) {
      test('$type → NoConnectionFailure', () async {
        expect(
          await failureOf(dioException(type)),
          const NoConnectionFailure(),
        );
      });
    }

    for (final statusCode in [401, 403]) {
      test('$statusCode → UnauthorizedFailure', () async {
        final failure = await failureOf(
          dioException(
            DioExceptionType.badResponse,
            response: response(statusCode, {'detail': 'Forbidden'}),
          ),
        );

        expect(failure, UnauthorizedFailure(statusCode: statusCode));
      });
    }

    test('400 с detail-строкой → ServerFailure<ServerError>', () async {
      final failure = await failureOf(
        dioException(
          DioExceptionType.badResponse,
          response: response(400, {'detail': 'Item not found'}),
        ),
      );

      expect(
        failure,
        const ServerFailure<ServerError>(
          model: ServerError(message: 'Item not found'),
          statusCode: 400,
        ),
      );
    });

    test('422 со списком ошибок → ServerFailure с validationErrors', () async {
      final failure = await failureOf(
        dioException(
          DioExceptionType.badResponse,
          response: response(422, {
            'detail': [
              {
                'loc': ['body', 'name'],
                'msg': 'field required',
                'type': 'value_error.missing',
              },
            ],
          }),
        ),
      );

      expect(
        failure,
        const ServerFailure<ServerError>(
          model: ServerError(
            message: 'field required',
            validationErrors: [
              ValidationError(
                loc: ['body', 'name'],
                msg: 'field required',
                type: 'value_error.missing',
              ),
            ],
          ),
          statusCode: 422,
        ),
      );
    });

    test('400 с detail-объектом → ServerFailure с code и details', () async {
      final failure = await failureOf(
        dioException(
          DioExceptionType.badResponse,
          response: response(400, {
            'detail': {
              'code': 'otp_invalid',
              'message': 'Invalid code',
              'attempts_left': 2,
            },
          }),
        ),
      );

      expect(
        failure,
        const ServerFailure<ServerError>(
          model: ServerError(
            message: 'Invalid code',
            code: 'otp_invalid',
            details: {
              'code': 'otp_invalid',
              'message': 'Invalid code',
              'attempts_left': 2,
            },
          ),
          statusCode: 400,
        ),
      );
    });

    test(
      '429 с detail-объектом → ServerFailure, а не UnauthorizedFailure',
      () async {
        final failure = await failureOf(
          dioException(
            DioExceptionType.badResponse,
            response: response(429, {
              'detail': {
                'code': 'otp_locked',
                'message': 'Phone is locked',
                'retry_after_sec': 900,
              },
            }),
          ),
        );

        expect(failure, isA<ServerFailure<ServerError>>());
        final model = (failure as ServerFailure<ServerError>).model;
        expect(failure.statusCode, 429);
        expect(model.code, 'otp_locked');
        expect(model.details['retry_after_sec'], 900);
      },
    );

    test('4xx с нечитаемым телом → NetworkInfraFailure', () async {
      final failure = await failureOf(
        dioException(
          DioExceptionType.badResponse,
          response: response(400, '<html>oops</html>'),
        ),
      );

      expect(failure, const NetworkInfraFailure(statusCode: 400));
    });

    test('5xx → NetworkInfraFailure даже с читаемым detail', () async {
      final failure = await failureOf(
        dioException(
          DioExceptionType.badResponse,
          response: response(503, {'detail': 'maintenance'}),
        ),
      );

      expect(failure, const NetworkInfraFailure(statusCode: 503));
    });

    test('5xx с кодом в detail → ServerFailure с исходным статусом', () async {
      final failure = await failureOf(
        dioException(
          DioExceptionType.badResponse,
          response: response(503, {
            'detail': {
              'code': 'mail_unavailable',
              'message': 'Mail service unavailable',
            },
          }),
        ),
      );

      expect(
        failure,
        const ServerFailure<ServerError>(
          model: ServerError(
            message: 'Mail service unavailable',
            code: 'mail_unavailable',
            details: {
              'code': 'mail_unavailable',
              'message': 'Mail service unavailable',
            },
          ),
          statusCode: 503,
        ),
      );
    });

    test('5xx с detail-объектом без кода → NetworkInfraFailure', () async {
      final failure = await failureOf(
        dioException(
          DioExceptionType.badResponse,
          response: response(500, {
            'detail': {'message': 'Internal error'},
          }),
        ),
      );

      expect(failure, const NetworkInfraFailure(statusCode: 500));
    });

    test('403 с кодом в detail → ServerFailure, а не Unauthorized', () async {
      final failure = await failureOf(
        dioException(
          DioExceptionType.badResponse,
          response: response(403, {
            'detail': {
              'code': 'email_not_verified',
              'message': 'Email is not verified',
              'resend_after_sec': 60,
            },
          }),
        ),
      );

      expect(failure, isA<ServerFailure<ServerError>>());
      final serverFailure = failure as ServerFailure<ServerError>;
      expect(serverFailure.statusCode, 403);
      expect(serverFailure.model.code, 'email_not_verified');
      expect(serverFailure.model.details['resend_after_sec'], 60);
    });

    test('403 с пустым кодом → UnauthorizedFailure', () async {
      final failure = await failureOf(
        dioException(
          DioExceptionType.badResponse,
          response: response(403, {
            'detail': {'code': '', 'message': 'Forbidden'},
          }),
        ),
      );

      expect(failure, const UnauthorizedFailure(statusCode: 403));
    });

    test('401 с кодом в detail → всё равно UnauthorizedFailure', () async {
      final failure = await failureOf(
        dioException(
          DioExceptionType.badResponse,
          response: response(401, {
            'detail': {
              'code': 'refresh_invalid',
              'message': 'Refresh token is invalid or expired',
            },
          }),
        ),
      );

      expect(failure, const UnauthorizedFailure(statusCode: 401));
    });

    test(
      '426 с кодом в detail → UpgradeRequiredFailure, не ServerFailure',
      () async {
        final failure = await failureOf(
          dioException(
            DioExceptionType.badResponse,
            response: response(426, {
              'detail': {
                'code': 'upgrade_required',
                'message': 'Update the app',
              },
            }),
          ),
        );

        expect(failure, const UpgradeRequiredFailure());
      },
    );

    test('badResponse без response → NetworkInfraFailure(-1)', () async {
      final failure = await failureOf(
        dioException(DioExceptionType.badResponse),
      );

      expect(failure, const NetworkInfraFailure(statusCode: -1));
    });

    test('cancel → RequestCancelledFailure', () async {
      final failure = await failureOf(dioException(DioExceptionType.cancel));

      expect(failure, const RequestCancelledFailure());
    });

    test('badCertificate → NetworkInfraFailure(-1)', () async {
      final failure = await failureOf(
        dioException(DioExceptionType.badCertificate),
      );

      expect(failure, isA<NetworkInfraFailure>());
      expect((failure as NetworkInfraFailure).statusCode, -1);
    });

    test('unknown с FormatException → ParseFailure', () async {
      const cause = FormatException('Unexpected character');
      final exception = DioException(
        requestOptions: requestOptions,
        error: cause,
      );

      final failure = await failureOf(exception);

      expect(failure, isA<ParseFailure>());
      expect((failure as ParseFailure).cause, cause);
    });

    test('unknown → UnhandledFailure с исходным исключением', () async {
      final exception = dioException(DioExceptionType.unknown);

      final failure = await failureOf(exception);

      expect(failure, isA<UnhandledFailure>());
      expect((failure as UnhandledFailure).error, same(exception));
    });
  });

  test('ParseError → ParseFailure с причиной', () async {
    const cause = FormatException('bad json');

    final failure = await failureOf(ParseError(cause, StackTrace.empty));

    expect(failure, isA<ParseFailure>());
    expect((failure as ParseFailure).cause, cause);
  });

  test('AppFailure проходит без изменений', () async {
    const original = MapFailure();

    expect(await failureOf(original), same(original));
  });

  test('чужое исключение → UnhandledFailure', () async {
    final error = StateError('boom');

    final failure = await failureOf(error);

    expect(failure, isA<UnhandledFailure>());
    expect((failure as UnhandledFailure).error, same(error));
  });

  group('логирование', () {
    test('упавший запрос уходит в лог с типом, статусом и адресом', () async {
      await failureOf(
        dioException(DioExceptionType.badResponse, response: response(500)),
      );

      expect(logger.warnings, hasLength(1));
      expect(
        logger.warnings.single,
        allOf(
          contains('NetworkInfraFailure'),
          contains('500'),
          contains('/test'),
        ),
      );
    });

    test('query запроса в лог не попадает — только путь', () async {
      final withQuery = RequestOptions(
        path: '/api/v1/geo/resolve',
        queryParameters: <String, dynamic>{'lat': 41.36, 'lon': 69.28},
      );

      await failureOf(
        DioException(
          requestOptions: withQuery,
          type: DioExceptionType.connectionError,
        ),
      );

      expect(
        logger.warnings.single,
        allOf(
          contains('GET /api/v1/geo/resolve'),
          isNot(contains('41.36')),
          isNot(contains('lat=')),
        ),
      );
    });

    test('чужое исключение тоже попадает в лог', () async {
      await failureOf(StateError('boom'));

      expect(logger.warnings.single, contains('UnhandledFailure'));
    });
  });
}
