import 'package:auth/domain/repository_interfaces/auth_repository.dart';
import 'package:auth/domain/repository_interfaces/consent_repository.dart';
import 'package:auth/domain/repository_interfaces/registration_draft_repository.dart';
import 'package:auth/domain/services/auth_links.dart';
import 'package:auth/domain/services/clock.dart';
import 'package:auth/domain/services/session_opener.dart';
import 'package:auth/domain/usecases/accept_disclaimer_use_case.dart';
import 'package:auth/domain/usecases/login_use_case.dart';
import 'package:auth/domain/usecases/read_registration_draft_use_case.dart';
import 'package:auth/domain/usecases/register_use_case.dart';
import 'package:auth/domain/usecases/request_password_reset_use_case.dart';
import 'package:auth/domain/usecases/resend_code_use_case.dart';
import 'package:auth/domain/usecases/resolve_start_target_use_case.dart';
import 'package:auth/domain/usecases/verify_email_use_case.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tokens/tokens.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

class MockConsentRepository extends Mock implements ConsentRepository {}

class MockRegistrationDraftRepository extends Mock
    implements RegistrationDraftRepository {}

class MockTokensService extends Mock implements TokensService {}

class MockSessionAccountService extends Mock implements SessionAccountService {}

class MockSessionOpener extends Mock implements SessionOpener {}

class MockClock extends Mock implements Clock {}

class MockLogger extends Mock implements Logger {}

class MockAuthLinks extends Mock implements AuthLinks {}

class MockResolveStartTargetUseCase extends Mock
    implements ResolveStartTargetUseCase {}

class MockAcceptDisclaimerUseCase extends Mock
    implements AcceptDisclaimerUseCase {}

class MockLoginUseCase extends Mock implements LoginUseCase {}

class MockReadRegistrationDraftUseCase extends Mock
    implements ReadRegistrationDraftUseCase {}

class MockRegisterUseCase extends Mock implements RegisterUseCase {}

class MockVerifyEmailUseCase extends Mock implements VerifyEmailUseCase {}

class MockResendCodeUseCase extends Mock implements ResendCodeUseCase {}

class MockRequestPasswordResetUseCase extends Mock
    implements RequestPasswordResetUseCase {}
