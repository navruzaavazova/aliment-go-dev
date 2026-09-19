import 'package:auth/domain/entities/consent.dart';
import 'package:auth/domain/usecases/accept_disclaimer_use_case.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/fake_clock.dart';
import '../../support/mocks.dart';

void main() {
  late MockConsentRepository consentRepository;
  late FakeClock clock;

  setUpAll(
    () => registerFallbackValue(
      Consent(version: 0, acceptedAt: DateTime.utc(2026)),
    ),
  );

  setUp(() {
    consentRepository = MockConsentRepository();
    clock = FakeClock(DateTime.utc(2026, 9, 20, 12, 30));
    when(() => consentRepository.accept(any())).thenAnswer((_) async {});
  });

  tearDown(() => clock.dispose());

  test('согласие — текущая версия текста и время по часам, в UTC', () async {
    final useCase = AcceptDisclaimerUseCase(
      consentRepository: consentRepository,
      clock: clock,
    );

    final result = await useCase(const EmptyUseCaseParams());

    expect(result, const Result<AppFailure, void>.success(null));
    verify(
      () => consentRepository.accept(
        Consent(
          version: currentDisclaimerVersion,
          acceptedAt: DateTime.utc(2026, 9, 20, 12, 30),
        ),
      ),
    ).called(1);
  });
}
