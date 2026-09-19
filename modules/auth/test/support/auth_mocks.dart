import 'fake_clock.dart';
import 'mocks.dart';

/// Моки слоя domain для экранов входа — один набор на тест. Их же берёт
/// тестовый DI-модуль, чтобы блоки получали то, что застабил тест.
class AuthMocks {
  final MockResolveStartTargetUseCase resolveStartTarget =
      MockResolveStartTargetUseCase();
  final MockAcceptDisclaimerUseCase acceptDisclaimer =
      MockAcceptDisclaimerUseCase();
  final MockLoginUseCase login = MockLoginUseCase();
  final MockReadRegistrationDraftUseCase readDraft =
      MockReadRegistrationDraftUseCase();
  final MockRegisterUseCase register = MockRegisterUseCase();
  final MockVerifyEmailUseCase verifyEmail = MockVerifyEmailUseCase();
  final MockResendCodeUseCase resendCode = MockResendCodeUseCase();
  final MockRequestPasswordResetUseCase requestReset =
      MockRequestPasswordResetUseCase();
  final MockAuthLinks links = MockAuthLinks();
  final FakeClock clock = FakeClock();

  Future<void> dispose() => clock.dispose();
}
