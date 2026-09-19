import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';
import 'package:tokens/data/interceptors/auth_interceptor.dart';
import 'package:tokens/domain/entities/auth_token.dart';
import 'package:tokens/domain/services/tokens_service.dart';

class _MockTokensService extends Mock implements TokensService {}

class _MockHttpClientAdapter extends Mock implements HttpClientAdapter {}

class _MockLogger extends Mock implements Logger {}

void main() {
  late _MockTokensService tokensService;
  late _MockHttpClientAdapter adapter;
  late _MockLogger logger;
  late Dio dio;

  const authorized = AuthToken(
    accessToken: 'access-1',
    refreshToken: 'refresh-1',
  );
  const refreshed = AuthToken(
    accessToken: 'access-2',
    refreshToken: 'refresh-2',
  );

  setUpAll(() => registerFallbackValue(RequestOptions()));

  setUp(() {
    tokensService = _MockTokensService();
    adapter = _MockHttpClientAdapter();
    logger = _MockLogger();
    dio = Dio(BaseOptions(baseUrl: 'https://api.test'))
      ..httpClientAdapter = adapter;
    dio.interceptors.add(
      AuthInterceptor(
        tokensService: tokensService,
        dio: () => dio,
        logger: logger,
      ),
    );
  });

  ResponseBody ok() => ResponseBody.fromString(
    '{"ok": true}',
    200,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );

  // Тело ошибки — строго по контракту из 01-analysis.md: {"detail": ...}.
  ResponseBody unauthorized() => ResponseBody.fromString(
    '{"detail": "Token expired"}',
    401,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );

  List<RequestOptions> capturedRequests() =>
      verify(() => adapter.fetch(captureAny(), any(), any())).captured
          .cast<RequestOptions>();

  final throws401 = throwsA(
    isA<DioException>().having(
      (e) => e.response?.statusCode,
      'response.statusCode',
      401,
    ),
  );

  group('onRequest', () {
    test('подставляет Authorization: Bearer при наличии access', () async {
      when(() => tokensService.getAuthToken())
          .thenAnswer((_) async => authorized);
      when(() => adapter.fetch(any(), any(), any()))
          .thenAnswer((_) async => ok());

      await dio.get<Object?>('/items');

      final request = capturedRequests().single;
      expect(request.headers['Authorization'], 'Bearer access-1');
    });

    test('гость: запрос уходит без Authorization', () async {
      when(() => tokensService.getAuthToken())
          .thenAnswer((_) async => AuthToken.empty);
      when(() => adapter.fetch(any(), any(), any()))
          .thenAnswer((_) async => ok());

      await dio.get<Object?>('/items');

      final request = capturedRequests().single;
      expect(request.headers.containsKey('Authorization'), isFalse);
    });
  });

  group('onError 401', () {
    test('refresh → повтор запроса один раз со свежим токеном', () async {
      var current = authorized;
      when(() => tokensService.getAuthToken()).thenAnswer((_) async => current);
      when(() => tokensService.refreshTokens())
          .thenAnswer((_) async => current = refreshed);
      var calls = 0;
      when(() => adapter.fetch(any(), any(), any()))
          .thenAnswer((_) async => ++calls == 1 ? unauthorized() : ok());

      final response = await dio.get<Object?>('/items');

      expect(response.data, {'ok': true});
      verify(() => tokensService.refreshTokens()).called(1);
      final requests = capturedRequests();
      expect(requests, hasLength(2));
      expect(requests.last.headers['Authorization'], 'Bearer access-2');
    });

    test('повторный 401 после refresh: наружу, без второго refresh', () async {
      var current = authorized;
      when(() => tokensService.getAuthToken()).thenAnswer((_) async => current);
      when(() => tokensService.refreshTokens())
          .thenAnswer((_) async => current = refreshed);
      when(() => adapter.fetch(any(), any(), any()))
          .thenAnswer((_) async => unauthorized());

      await expectLater(dio.get<Object?>('/items'), throws401);

      verify(() => tokensService.refreshTokens()).called(1);
      expect(capturedRequests(), hasLength(2));
    });

    test(
      'guard: пару уже обновил параллельный запрос — повтор без refresh',
      () async {
        var current = authorized;
        when(() => tokensService.getAuthToken())
            .thenAnswer((_) async => current);
        var calls = 0;
        when(() => adapter.fetch(any(), any(), any())).thenAnswer((_) async {
          if (++calls == 1) {
            // Пока запрос летел, «другой» запрос обновил пару.
            current = refreshed;

            return unauthorized();
          }

          return ok();
        });

        final response = await dio.get<Object?>('/items');

        expect(response.data, {'ok': true});
        verifyNever(() => tokensService.refreshTokens());
        expect(
          capturedRequests().last.headers['Authorization'],
          'Bearer access-2',
        );
      },
    );

    test('мёртвый refresh: исходный 401 наружу, повтора нет', () async {
      when(() => tokensService.getAuthToken())
          .thenAnswer((_) async => authorized);
      when(() => tokensService.refreshTokens())
          .thenThrow(const UnauthorizedFailure(statusCode: 401));
      when(() => adapter.fetch(any(), any(), any()))
          .thenAnswer((_) async => unauthorized());

      await expectLater(dio.get<Object?>('/items'), throws401);

      expect(capturedRequests(), hasLength(1));
    });

    test(
      'гость без refresh-токена: 401 наружу, refresh не вызывается',
      () async {
        when(() => tokensService.getAuthToken())
            .thenAnswer((_) async => AuthToken.empty);
        when(() => adapter.fetch(any(), any(), any()))
            .thenAnswer((_) async => unauthorized());

        await expectLater(dio.get<Object?>('/items'), throws401);

        verifyNever(() => tokensService.refreshTokens());
        expect(capturedRequests(), hasLength(1));
      },
    );

    test('оффлайн во время refresh: наружу «нет сети», а не 401', () async {
      when(() => tokensService.getAuthToken())
          .thenAnswer((_) async => authorized);
      when(() => tokensService.refreshTokens())
          .thenThrow(const NoConnectionFailure());
      when(() => adapter.fetch(any(), any(), any()))
          .thenAnswer((_) async => unauthorized());

      await expectLater(
        dio.get<Object?>('/items'),
        throwsA(
          isA<DioException>()
              .having((e) => e.type, 'type', DioExceptionType.connectionError)
              .having((e) => e.error, 'error', isA<NoConnectionFailure>()),
        ),
      );

      expect(capturedRequests(), hasLength(1));
    });

    test(
      'access пуст, refresh жив (частично упавший clear): refresh вызывается',
      () async {
        var current = const AuthToken(
          accessToken: '',
          refreshToken: 'refresh-1',
        );
        when(() => tokensService.getAuthToken())
            .thenAnswer((_) async => current);
        when(() => tokensService.refreshTokens())
            .thenAnswer((_) async => current = refreshed);
        var calls = 0;
        when(() => adapter.fetch(any(), any(), any()))
            .thenAnswer((_) async => ++calls == 1 ? unauthorized() : ok());

        final response = await dio.get<Object?>('/items');

        expect(response.data, {'ok': true});
        verify(() => tokensService.refreshTokens()).called(1);
        expect(
          capturedRequests().last.headers['Authorization'],
          'Bearer access-2',
        );
      },
    );

    test(
      'параллельный refresh умер и очистил access: повтора нет, 401 наружу',
      () async {
        var current = authorized;
        when(() => tokensService.getAuthToken())
            .thenAnswer((_) async => current);
        when(() => adapter.fetch(any(), any(), any())).thenAnswer((_) async {
          // Пока запрос летел, «другой» запрос словил мёртвый refresh:
          // access затёрт, refresh ещё лежит (частично упавший clear).
          current = const AuthToken(accessToken: '', refreshToken: 'refresh-1');

          return unauthorized();
        });

        await expectLater(dio.get<Object?>('/items'), throws401);

        verifyNever(() => tokensService.refreshTokens());
        expect(capturedRequests(), hasLength(1));
      },
    );
  });

  group('storage недоступен', () {
    test('onRequest: запрос уходит без Authorization', () async {
      when(() => tokensService.getAuthToken())
          .thenThrow(Exception('keychain locked'));
      when(() => adapter.fetch(any(), any(), any()))
          .thenAnswer((_) async => ok());

      final response = await dio.get<Object?>('/items');

      expect(response.data, {'ok': true});
      final request = capturedRequests().single;
      expect(request.headers.containsKey('Authorization'), isFalse);
      // Молча глотать сбой storage нельзя — в ленте должен остаться след.
      verify(
        () => logger.warning(
          any(),
          error: any(named: 'error'),
          stackTrace: any(named: 'stackTrace'),
        ),
      ).called(1);
    });

    test('onError: 401 наружу как есть, refresh не вызывается', () async {
      when(() => tokensService.getAuthToken())
          .thenThrow(Exception('keychain locked'));
      when(() => adapter.fetch(any(), any(), any()))
          .thenAnswer((_) async => unauthorized());

      await expectLater(dio.get<Object?>('/items'), throws401);

      verifyNever(() => tokensService.refreshTokens());
      expect(capturedRequests(), hasLength(1));
    });
  });
}
