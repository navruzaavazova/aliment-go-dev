import 'package:alimentgo/core/app_restarter_impl.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tokens/tokens.dart';

class _MockTokensService extends Mock implements TokensService {}

class _MockLogger extends Mock implements Logger {}

void main() {
  late _MockTokensService tokensService;
  late _MockLogger logger;
  late int restartCalls;

  AppRestarterImpl buildRestarter() => AppRestarterImpl(
    tokensService: tokensService,
    restartApp: () async => restartCalls++,
    logger: logger,
  );

  setUpAll(() => registerFallbackValue(StackTrace.empty));

  setUp(() {
    tokensService = _MockTokensService();
    logger = _MockLogger();
    restartCalls = 0;

    when(tokensService.clear).thenAnswer((_) async {});
  });

  group('AppRestarterImpl', () {
    test('чистит сессию, потом перезапускает', () async {
      await buildRestarter().restart();

      verifyInOrder([() => logger.info(any()), tokensService.clear]);
      expect(restartCalls, 1);
    });

    test('сервер тот же — сессия остаётся, рестарт есть (AG-0059)', () async {
      await buildRestarter().restart(keepSession: true);

      verifyNever(tokensService.clear);
      expect(restartCalls, 1);
    });

    test('сбой очистки токенов не отменяет рестарт', () async {
      final error = Exception('keychain locked');
      when(tokensService.clear).thenThrow(error);

      await buildRestarter().restart();

      // Иначе экран останется со спиннером навсегда.
      expect(restartCalls, 1);
      verify(() => logger.error(error, any(), message: any(named: 'message')))
          .called(1);
    });
  });
}
