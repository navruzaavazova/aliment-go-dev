import 'package:auth/domain/entities/consent.dart';
import 'package:auth/domain/entities/start_target.dart';
import 'package:auth/domain/usecases/resolve_start_target_use_case.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/mocks.dart';

void main() {
  late MockConsentRepository consentRepository;
  late MockRegistrationDraftRepository draftRepository;
  late MockTokensService tokensService;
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
    logger = MockLogger();
    useCase = ResolveStartTargetUseCase(
      consentRepository: consentRepository,
      draftRepository: draftRepository,
      tokensService: tokensService,
      logger: logger,
    );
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

    test('согласие есть, сессия жива — список дел', () async {
      when(consentRepository.read).thenAnswer((_) async => current);
      when(tokensService.hasLiveSession).thenAnswer((_) async => true);

      expect(await resolve(), StartTarget.home);
    });

    test('согласие есть, сессии нет — вход', () async {
      when(consentRepository.read).thenAnswer((_) async => current);
      when(tokensService.hasLiveSession).thenAnswer((_) async => false);

      expect(await resolve(), StartTarget.login);
    });

    test('чистка упала — всё равно S0, причина в логе', () async {
      when(consentRepository.read).thenAnswer((_) async => null);
      when(tokensService.clear).thenThrow(PlatformException(code: 'keychain'));

      expect(await resolve(), StartTarget.disclaimer);
      verify(() => logger.error(any(), any(), message: any(named: 'message')))
          .called(1);
    });
  });
}
