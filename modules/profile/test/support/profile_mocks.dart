import 'package:case_data/case_data.dart';
import 'package:common_base/services.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:mocktail/mocktail.dart';
import 'package:profile/data/data_source/account_remote_data_source.dart';
import 'package:profile/domain/entities/account.dart';
import 'package:profile/domain/repository_interfaces/account_repository.dart';
import 'package:profile/domain/services/account_sign_out.dart';
import 'package:profile/domain/usecases/delete_account_use_case.dart';
import 'package:profile/domain/usecases/load_account_use_case.dart';
import 'package:profile/domain/usecases/logout_use_case.dart';
import 'package:profile/domain/usecases/prepare_logout_use_case.dart';
import 'package:profile/domain/usecases/read_profile_session_use_case.dart';
import 'package:tokens/tokens.dart';

class MockTokensService extends Mock implements TokensService {}

class MockSessionAccountService extends Mock implements SessionAccountService {}

class MockAccountRepository extends Mock implements AccountRepository {}

class MockAccountRemoteDataSource extends Mock
    implements AccountRemoteDataSource {}

class MockAccountSignOut extends Mock implements AccountSignOut {}

class MockLocalIntakeDraftService extends Mock
    implements LocalIntakeDraftService {}

class MockAppInfoService extends Mock implements AppInfoService {}

class MockLogger extends Mock implements Logger {}

class MockReadSession extends Mock implements ReadProfileSessionUseCase {}

class MockLoadAccount extends Mock implements LoadAccountUseCase {}

class MockPrepareLogout extends Mock implements PrepareLogoutUseCase {}

class MockLogout extends Mock implements LogoutUseCase {}

class MockDeleteAccount extends Mock implements DeleteAccountUseCase {}

/// Чистильщик локальных данных: считает вызовы, по флагу падает.
class SpyReset implements LocalDataReset {
  SpyReset(this.log, this.name, {this.fails = false});

  final List<String> log;
  final String name;
  final bool fails;

  @override
  Future<void> clear() async {
    log.add(name);
    if (fails) throw StateError('prefs');
  }
}

final Account testAccount = Account(
  email: 'm.ivanova@mail.ru',
  createdAt: DateTime(2026, 9, 18),
  counts: const AccountCounts(
    casesActive: 2,
    casesTotal: 3,
    documents: 23,
    submissions: 9,
  ),
);
