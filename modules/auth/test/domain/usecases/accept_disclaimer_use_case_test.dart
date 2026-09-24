import 'package:auth/domain/entities/consent.dart';
import 'package:auth/domain/usecases/accept_disclaimer_use_case.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/fake_clock.dart';
import '../../support/mocks.dart';

void main() {
  late MockConsentRepository consentRepository;
  late MockLogger logger;
  late FakeClock clock;
  late AcceptDisclaimerUseCase useCase;

  setUpAll(() {
    registerFallbackValue(Consent(version: 0, acceptedAt: DateTime.utc(2026)));
    registerFallbackValue(StackTrace.empty);
  });

  setUp(() {
    consentRepository = MockConsentRepository();
    logger = MockLogger();
    clock = FakeClock(DateTime.utc(2026, 9, 20, 12, 30));
    useCase = AcceptDisclaimerUseCase(
      consentRepository: consentRepository,
      clock: clock,
      logger: logger,
    );
    when(() => consentRepository.accept(any())).thenAnswer((_) async {});
    when(consentRepository.read).thenAnswer((_) async => null);
  });

  tearDown(() => clock.dispose());

  test('согласие — текущая версия текста и время по часам, в UTC', () async {
    final result = await useCase(const EmptyUseCaseParams());

    expect(result, const Result<AppFailure, bool>.success(true));
    verify(
      () => consentRepository.accept(
        Consent(
          version: currentDisclaimerVersion,
          acceptedAt: DateTime.utc(2026, 9, 20, 12, 30),
        ),
      ),
    ).called(1);
  });

  test('хранилище упало — UnhandledFailure в Result и запись в лог', () async {
    final error = PlatformException(code: 'prefs');
    when(() => consentRepository.accept(any())).thenThrow(error);

    final result = await useCase(const EmptyUseCaseParams());

    final failure = result.fold(
      onFailure: (failure) => failure,
      onSuccess: (_) => null,
    );
    expect(
      failure,
      isA<UnhandledFailure>().having((f) => f.error, 'error', error),
    );
    verify(() => logger.error(error, any(), message: any(named: 'message')))
        .called(1);
  });

  test('согласие уже было (новая версия текста) — не первое', () async {
    when(consentRepository.read).thenAnswer(
      (_) async => Consent(version: 0, acceptedAt: DateTime.utc(2026)),
    );

    final result = await useCase(const EmptyUseCaseParams());

    expect(result, const Result<AppFailure, bool>.success(false));
  });
}
