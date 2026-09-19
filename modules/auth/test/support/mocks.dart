import 'package:auth/domain/repository_interfaces/auth_repository.dart';
import 'package:auth/domain/repository_interfaces/consent_repository.dart';
import 'package:auth/domain/repository_interfaces/registration_draft_repository.dart';
import 'package:auth/domain/services/clock.dart';
import 'package:auth/domain/services/session_opener.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tokens/tokens.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

class MockConsentRepository extends Mock implements ConsentRepository {}

class MockRegistrationDraftRepository extends Mock
    implements RegistrationDraftRepository {}

class MockTokensService extends Mock implements TokensService {}

class MockSessionOpener extends Mock implements SessionOpener {}

class MockClock extends Mock implements Clock {}

class MockLogger extends Mock implements Logger {}
