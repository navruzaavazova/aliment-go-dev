import 'package:auth/domain/services/session_opener.dart';
import 'package:common_base/services.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tokens/tokens.dart';

import '../../support/fixtures.dart';
import '../../support/mocks.dart';

class _SpyListener implements SessionOpenedListener {
  _SpyListener(this.onOpened);

  final void Function() onOpened;

  @override
  void onSessionOpened() => onOpened();
}

void main() {
  late List<String> calls;
  late MockTokensService tokensService;
  late MockSessionAccountService accounts;
  late MockRegistrationDraftRepository draftRepository;
  late MockLogger logger;
  late SessionOpener opener;

  setUpAll(() {
    registerFallbackValue(testToken);
    registerFallbackValue(StackTrace.empty);
  });

  setUp(() {
    tokensService = MockTokensService();
    accounts = MockSessionAccountService();
    draftRepository = MockRegistrationDraftRepository();
    logger = MockLogger();
    calls = [];
    opener = SessionOpener(
      tokensService: tokensService,
      accounts: accounts,
      draftRepository: draftRepository,
      listeners: [
        _SpyListener(() => calls.add('first')),
        _SpyListener(() => calls.add('second')),
      ],
      logger: logger,
    );
    when(() => tokensService.saveAuthToken(any())).thenAnswer((_) async {});
    when(draftRepository.clear).thenAnswer((_) async {});
    when(() => accounts.settle(any())).thenAnswer((_) async {
      calls.add('settle');

      return PreviousSession.none;
    });
  });

  group('SessionOpener', () {
    test('пара — в хранилище, черновик — прочь', () async {
      await opener.open(testToken, email: testEmail);

      verifyInOrder(<void Function()>[
        () => tokensService.saveAuthToken(testToken),
        draftRepository.clear,
      ]);
    });

    test('пара не сохранилась — UnhandledFailure и запись в лог', () async {
      final error = PlatformException(code: 'keychain');
      when(() => tokensService.saveAuthToken(any())).thenThrow(error);

      await expectLater(
        opener.open(testToken, email: testEmail),
        throwsA(isA<UnhandledFailure>().having((f) => f.error, 'error', error)),
      );
      verify(() => logger.error(error, any(), message: any(named: 'message')))
          .called(1);
      verifyNever(draftRepository.clear);
      verifyNever(() => accounts.settle(any()));
      expect(calls, isEmpty);
    });

    test('ошибка приложения из хранилища пробрасывается как есть', () async {
      const failure = CustomFailure(message: 'storage');
      when(() => tokensService.saveAuthToken(any())).thenThrow(failure);

      await expectLater(
        opener.open(testToken, email: testEmail),
        throwsA(failure),
      );
    });

    test('черновик не очистился — сессия всё равно открыта', () async {
      when(draftRepository.clear).thenThrow(PlatformException(code: 'x'));

      await opener.open(testToken, email: testEmail);

      verify(() => tokensService.saveAuthToken(testToken)).called(1);
      verify(() => logger.error(any(), any(), message: any(named: 'message')))
          .called(1);
    });

    test('слушатели входа — после сохранения пары, каждый', () async {
      when(() => tokensService.saveAuthToken(any())).thenAnswer((_) async {
        expect(calls, isEmpty);
      });

      await opener.open(testToken, email: testEmail);

      expect(calls, ['settle', 'first', 'second']);
    });

    test('слушатель упал — вход не сломан, остальные оповещены', () async {
      opener = SessionOpener(
        tokensService: tokensService,
        accounts: accounts,
        draftRepository: draftRepository,
        listeners: [
          _SpyListener(() => throw StateError('listener')),
          _SpyListener(() => calls.add('second')),
        ],
        logger: logger,
      );

      await opener.open(testToken, email: testEmail);

      expect(calls, ['settle', 'second']);
      verify(() => logger.error(any(), any(), message: any(named: 'message')))
          .called(1);
    });

    test(
      'сверка — по почте входа, до слушателей; итог — наружу (D70)',
      () async {
        when(() => accounts.settle(any())).thenAnswer((_) async {
          expect(calls, isEmpty, reason: 'слушатели ждут сверки');
          calls.add('settle');

          return PreviousSession.reset;
        });

        final previous = await opener.open(testToken, email: testEmail);

        expect(previous, PreviousSession.reset);
        verify(() => accounts.settle(testEmail.value)).called(1);
        expect(calls, ['settle', 'first', 'second']);
      },
    );
  });
}
