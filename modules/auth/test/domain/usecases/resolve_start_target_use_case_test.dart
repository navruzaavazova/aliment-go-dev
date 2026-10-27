import 'package:auth/domain/entities/consent.dart';
import 'package:auth/domain/entities/start_target.dart';
import 'package:auth/domain/usecases/resolve_start_target_use_case.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tokens/tokens.dart';

import '../../support/mocks.dart';

void main() {
  late MockConsentRepository consentRepository;
  late MockRegistrationDraftRepository draftRepository;
  late MockTokensService tokensService;
  late MockSessionAccountService accounts;
  late MockLogger logger;
  late ResolveStartTargetUseCase useCase;

  final acceptedAt = DateTime.utc(2026, 9, 20);
  final current = Consent(
    version: currentDisclaimerVersion,
    acceptedAt: acceptedAt,
  );

  setUpAll(() => registerFallbackValue(StackTrace.empty));

  setUp(() {
    consentRepository = MockConsentRepository();
    draftRepository = MockRegistrationDraftRepository();
    tokensService = MockTokensService();
    accounts = MockSessionAccountService();
    logger = MockLogger();
    useCase = ResolveStartTargetUseCase(
      consentRepository: consentRepository,
      draftRepository: draftRepository,
      tokensService: tokensService,
      accounts: accounts,
      logger: logger,
    );
    when(accounts.pendingExpired).thenAnswer((_) async => null);
    when(tokensService.clear).thenAnswer((_) async {});
    when(draftRepository.clear).thenAnswer((_) async {});
  });

  Future<StartTarget?> resolve() async =>
      (await useCase(const EmptyUseCaseParams()))
          .fold(onFailure: (_) => null, onSuccess: (target) => target);

  group('ResolveStartTargetUseCase', () {
    test('согласия нет — S0, сессия и черновик вычищены', () async {
      when(consentRepository.read).thenAnswer((_) async => null);

      expect(await resolve(), StartTarget.disclaimer);
      verify(tokensService.clear).called(1);
      verify(draftRepository.clear).called(1);
      verifyNever(tokensService.hasLiveSession);
    });

    test('согласие со старым текстом — S0, сессия не трогается', () async {
      when(consentRepository.read).thenAnswer(
        (_) async => Consent(
          version: currentDisclaimerVersion - 1,
          acceptedAt: acceptedAt,
        ),
      );

      expect(await resolve(), StartTarget.disclaimer);
      verifyNever(tokensService.clear);
      verifyNever(tokensService.hasLiveSession);
    });

    test('согласие есть — список дел, сессию старт не спрашивает', () async {
      // D43: приложение открывается гостем, вход требует гвард
      // на защищённом экране — не старт.
      when(consentRepository.read).thenAnswer((_) async => current);

      expect(await resolve(), StartTarget.home);
      verifyNever(tokensService.hasLiveSession);
    });

    test('чистка упала — всё равно S0, причина в логе', () async {
      when(consentRepository.read).thenAnswer((_) async => null);
      when(tokensService.clear).thenThrow(PlatformException(code: 'keychain'));

      expect(await resolve(), StartTarget.disclaimer);
      verify(() => logger.error(any(), any(), message: any(named: 'message')))
          .called(1);
    });

    test('истёкшая сессия ждёт входа — вход с её почтой (D70)', () async {
      when(consentRepository.read).thenAnswer((_) async => current);
      when(accounts.pendingExpired).thenAnswer(
        (_) async => ExpiredSession(
          email: 'm.ivanova@mail.ru',
          expiredAt: DateTime(2026, 10, 27),
        ),
      );

      expect(
        await resolve(),
        const StartSessionExpired(email: 'm.ivanova@mail.ru'),
      );
    });
  });
}
