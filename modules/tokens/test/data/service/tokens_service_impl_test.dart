import 'dart:async';

import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tokens/data/data_source/tokens_remote_data_source.dart';
import 'package:tokens/data/dto/refresh_token_request.dart';
import 'package:tokens/data/dto/refresh_token_response.dart';
import 'package:tokens/data/service/tokens_service_impl.dart';
import 'package:tokens/data/storage/token_pair_storage.dart';
import 'package:tokens/domain/entities/auth_token.dart';
import 'package:tokens/domain/services/session_lifecycle_service.dart';

class _MockTokenPairStorage extends Mock implements TokenPairStorage {}

class _MockTokensRemoteDataSource extends Mock
    implements TokensRemoteDataSource {}

class _MockSessionLifecycleService extends Mock
    implements SessionLifecycleService {}

class _MockLogger extends Mock implements Logger {}

void main() {
  late _MockTokenPairStorage storage;
  late _MockTokensRemoteDataSource remote;
  late _MockSessionLifecycleService lifecycle;
  late _MockLogger logger;
  late TokensServiceImpl service;

  const storedToken = AuthToken(
    accessToken: 'access-old',
    refreshToken: 'refresh-old',
  );
  const newToken = AuthToken(
    accessToken: 'access-new',
    refreshToken: 'refresh-new',
  );
  const response = RefreshTokenResponse(
    accessToken: 'access-new',
    refreshToken: 'refresh-new',
  );

  setUpAll(() {
    registerFallbackValue(const RefreshTokenRequest(refreshToken: ''));
    registerFallbackValue(AuthToken.empty);
    registerFallbackValue(StackTrace.empty);
  });

  setUp(() {
    storage = _MockTokenPairStorage();
    remote = _MockTokensRemoteDataSource();
    lifecycle = _MockSessionLifecycleService();
    logger = _MockLogger();
    service = TokensServiceImpl(
      storage: storage,
      remoteDataSource: remote,
      sessionLifecycle: lifecycle,
      logger: logger,
    );

    when(() => storage.read()).thenAnswer((_) async => storedToken);
    when(() => storage.write(any())).thenAnswer((_) async {});
    when(() => storage.clear()).thenAnswer((_) async {});
    when(() => lifecycle.onSessionExpired()).thenAnswer((_) async {});
  });

  group('hasLiveSession', () {
    test('полная пара — сессия жива', () async {
      expect(await service.hasLiveSession(), isTrue);
    });

    test('пустая пара — сессии нет', () async {
      when(() => storage.read()).thenAnswer((_) async => AuthToken.empty);

      expect(await service.hasLiveSession(), isFalse);
    });

    test('половина пары — сессии нет', () async {
      when(() => storage.read()).thenAnswer(
        (_) async => const AuthToken(accessToken: 'access', refreshToken: ''),
      );

      expect(await service.hasLiveSession(), isFalse);
    });

    test('сбой хранилища — сессии нет, ошибка в логе и не наружу', () async {
      when(() => storage.read())
          .thenThrow(const CustomFailure(message: 'secure storage недоступен'));

      expect(await service.hasLiveSession(), isFalse);
      verify(() => logger.error(any(), any(), message: any(named: 'message')))
          .called(1);
    });

    test('зависшее чтение — сессии нет по таймауту', () async {
      when(() => storage.read())
          .thenAnswer((_) => Completer<AuthToken>().future);

      expect(
        await service.hasLiveSession().timeout(const Duration(seconds: 5)),
        isFalse,
      );
      verify(() => logger.error(any(), any(), message: any(named: 'message')))
          .called(1);
    });
  });

  group('refreshTokens', () {
    test('успех: шлёт текущий refresh-токен, сохраняет новую пару', () async {
      when(() => remote.refreshTokens(any())).thenAnswer((_) async => response);

      await service.refreshTokens();

      final request =
          verify(() => remote.refreshTokens(captureAny())).captured.single
              as RefreshTokenRequest;
      expect(request.refreshToken, 'refresh-old');
      verify(() => storage.write(newToken)).called(1);
    });

    test('single-flight: параллельные вызовы ждут один запрос', () async {
      final completer = Completer<RefreshTokenResponse>();
      when(() => remote.refreshTokens(any()))
          .thenAnswer((_) => completer.future);

      final first = service.refreshTokens();
      final second = service.refreshTokens();
      completer.complete(response);
      await Future.wait([first, second]);

      verify(() => remote.refreshTokens(any())).called(1);
      verify(() => storage.write(newToken)).called(1);
    });

    test('single-flight: ошибка прилетает обоим ожидающим', () async {
      final completer = Completer<RefreshTokenResponse>();
      when(() => remote.refreshTokens(any()))
          .thenAnswer((_) => completer.future);

      final first = service.refreshTokens();
      final second = service.refreshTokens();
      // Матчеры навешиваем до ошибки, чтобы ни один future не остался
      // без слушателя (unhandled async error).
      final expectations = Future.wait([
        expectLater(first, throwsA(isA<UnauthorizedFailure>())),
        expectLater(second, throwsA(isA<UnauthorizedFailure>())),
      ]);
      completer.completeError(const UnauthorizedFailure(statusCode: 401));
      await expectations;

      verify(() => remote.refreshTokens(any())).called(1);
      verify(() => lifecycle.onSessionExpired()).called(1);
    });

    test(
      'после завершения refresh следующий вызов делает новый запрос',
      () async {
        when(() => remote.refreshTokens(any()))
            .thenAnswer((_) async => response);

        await service.refreshTokens();
        await service.refreshTokens();

        verify(() => remote.refreshTokens(any())).called(2);
      },
    );

    test('401 от refresh: clear + onSessionExpired + rethrow', () async {
      when(() => remote.refreshTokens(any()))
          .thenThrow(const UnauthorizedFailure(statusCode: 401));

      await expectLater(
        service.refreshTokens(),
        throwsA(isA<UnauthorizedFailure>()),
      );

      verify(() => storage.clear()).called(1);
      verify(() => lifecycle.onSessionExpired()).called(1);
      verifyNever(() => storage.write(any()));
    });

    test('оффлайн при refresh: токены целы, сессия не завершается', () async {
      when(() => remote.refreshTokens(any()))
          .thenThrow(const NoConnectionFailure());

      await expectLater(
        service.refreshTokens(),
        throwsA(isA<NoConnectionFailure>()),
      );

      verifyNever(() => storage.clear());
      verifyNever(() => storage.write(any()));
      verifyNever(() => lifecycle.onSessionExpired());
    });

    test('нет refresh-токена: UnauthorizedFailure без похода в сеть', () async {
      when(() => storage.read()).thenAnswer((_) async => AuthToken.empty);

      await expectLater(
        service.refreshTokens(),
        throwsA(isA<UnauthorizedFailure>()),
      );

      verifyNever(() => remote.refreshTokens(any()));
    });
  });

  test('getAuthToken / saveAuthToken / clear делегируют в storage', () async {
    expect(await service.getAuthToken(), storedToken);

    await service.saveAuthToken(newToken);
    verify(() => storage.write(newToken)).called(1);

    await service.clear();
    verify(() => storage.clear()).called(1);
  });
}
