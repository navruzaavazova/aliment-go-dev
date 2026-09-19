import 'package:auth/domain/services/session_opener.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/fixtures.dart';
import '../../support/mocks.dart';

void main() {
  late MockTokensService tokensService;
  late MockRegistrationDraftRepository draftRepository;
  late MockLogger logger;
  late SessionOpener opener;

  setUpAll(() {
    registerFallbackValue(testToken);
    registerFallbackValue(StackTrace.empty);
  });

  setUp(() {
    tokensService = MockTokensService();
    draftRepository = MockRegistrationDraftRepository();
    logger = MockLogger();
    opener = SessionOpener(
      tokensService: tokensService,
      draftRepository: draftRepository,
      logger: logger,
    );
    when(() => tokensService.saveAuthToken(any())).thenAnswer((_) async {});
    when(draftRepository.clear).thenAnswer((_) async {});
  });

  group('SessionOpener', () {
    test('пара — в хранилище, черновик — прочь', () async {
      await opener.open(testToken);

      verifyInOrder(<void Function()>[
        () => tokensService.saveAuthToken(testToken),
        draftRepository.clear,
      ]);
    });

    test('пара не сохранилась — UnhandledFailure и запись в лог', () async {
      final error = PlatformException(code: 'keychain');
      when(() => tokensService.saveAuthToken(any())).thenThrow(error);

      await expectLater(
        opener.open(testToken),
        throwsA(isA<UnhandledFailure>().having((f) => f.error, 'error', error)),
      );
      verify(() => logger.error(error, any(), message: any(named: 'message')))
          .called(1);
      verifyNever(draftRepository.clear);
    });

    test('ошибка приложения из хранилища пробрасывается как есть', () async {
      const failure = CustomFailure(message: 'storage');
      when(() => tokensService.saveAuthToken(any())).thenThrow(failure);

      await expectLater(opener.open(testToken), throwsA(failure));
    });

    test('черновик не очистился — сессия всё равно открыта', () async {
      when(draftRepository.clear).thenThrow(PlatformException(code: 'x'));

      await opener.open(testToken);

      verify(() => tokensService.saveAuthToken(testToken)).called(1);
      verify(() => logger.error(any(), any(), message: any(named: 'message')))
          .called(1);
    });
  });
}
