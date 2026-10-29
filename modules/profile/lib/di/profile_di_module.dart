import 'package:case_data/case_data.dart';
import 'package:common_base/di.dart';
import 'package:common_base/services.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:network/network.dart';
import 'package:profile/data/data_source/account_remote_data_source.dart';
import 'package:profile/data/repository/account_repository_impl.dart';
import 'package:profile/data/service/account_sign_out_impl.dart';
import 'package:profile/domain/repository_interfaces/account_repository.dart';
import 'package:profile/domain/services/account_sign_out.dart';
import 'package:profile/domain/usecases/delete_account_use_case.dart';
import 'package:profile/domain/usecases/load_account_use_case.dart';
import 'package:profile/domain/usecases/logout_use_case.dart';
import 'package:profile/domain/usecases/prepare_logout_use_case.dart';
import 'package:profile/domain/usecases/read_profile_session_use_case.dart';
import 'package:profile/presentation/delete_account/bloc/delete_account_bloc.dart';
import 'package:profile/presentation/profile/bloc/profile_bloc.dart';
import 'package:tokens/tokens.dart';

/// DI профиля — один на S11 и шаг 2 удаления: скоуп считает ссылки,
/// экраны делят его, пока открыт хоть один.
///
/// Из корневого скоупа: `RestClientService`, `TokensService`,
/// `SessionAccountService`, список `LocalDataReset` (что стирается при
/// выходе, D71), `LocalIntakeDraftService`, `AppInfoService`, `Logger`.
class ProfileDiModule extends BaseDiModule {
  const ProfileDiModule();

  @override
  void initModule(GetIt getIt) {
    getIt
      ///
      /// Data
      ..registerFactory<AccountRemoteDataSource>(
        () =>
            AccountRemoteDataSourceImpl(restClient: getIt<RestClientService>()),
      )
      ..registerFactory<AccountRepository>(
        () => AccountRepositoryImpl(
          remoteDataSource: getIt<AccountRemoteDataSource>(),
        ),
      )
      ..registerFactory<AccountSignOut>(
        () => AccountSignOutImpl(
          tokensService: getIt<TokensService>(),
          localData: getIt<List<LocalDataReset>>(),
          accounts: getIt<SessionAccountService>(),
          repository: getIt<AccountRepository>(),
          logger: getIt<Logger>(),
        ),
      )
      ///
      /// Domain
      ..registerFactory(
        () => ReadProfileSessionUseCase(
          tokensService: getIt<TokensService>(),
          accounts: getIt<SessionAccountService>(),
        ),
      )
      ..registerFactory(
        () => LoadAccountUseCase(repository: getIt<AccountRepository>()),
      )
      ..registerFactory(
        () => PrepareLogoutUseCase(
          drafts: getIt<LocalIntakeDraftService>(),
          logger: getIt<Logger>(),
        ),
      )
      ..registerFactory(() => LogoutUseCase(signOut: getIt<AccountSignOut>()))
      ..registerFactory(
        () => DeleteAccountUseCase(
          repository: getIt<AccountRepository>(),
          signOut: getIt<AccountSignOut>(),
        ),
      )
      ///
      /// Presentation
      ..registerFactory(
        () => ProfileBloc(
          readSession: getIt<ReadProfileSessionUseCase>(),
          loadAccount: getIt<LoadAccountUseCase>(),
          prepareLogout: getIt<PrepareLogoutUseCase>(),
          logout: getIt<LogoutUseCase>(),
          appInfo: getIt<AppInfoService>(),
        ),
      )
      ..registerFactoryParam<DeleteAccountBloc, String, void>(
        (email, _) => DeleteAccountBloc(
          email: email,
          delete: getIt<DeleteAccountUseCase>(),
        ),
      );
  }
}
