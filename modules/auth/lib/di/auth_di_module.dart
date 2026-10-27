import 'package:auth/data/data_source/auth_remote_data_source.dart';
import 'package:auth/data/repository/auth_repository_impl.dart';
import 'package:auth/data/repository/consent_repository_impl.dart';
import 'package:auth/data/repository/registration_draft_repository_impl.dart';
import 'package:auth/data/service/auth_links_impl.dart';
import 'package:auth/data/service/system_clock.dart';
import 'package:auth/domain/entities/auth_config.dart';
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
import 'package:auth/presentation/disclaimer/bloc/disclaimer_bloc.dart';
import 'package:auth/presentation/login/bloc/login_bloc.dart';
import 'package:auth/presentation/password_reset/bloc/password_reset_bloc.dart';
import 'package:auth/presentation/register/bloc/register_bloc.dart';
import 'package:auth/presentation/start/bloc/start_bloc.dart';
import 'package:auth/presentation/verify_email/bloc/verify_email_bloc.dart';
import 'package:auth/presentation/verify_email/verify_email_args.dart';
import 'package:common_base/di.dart';
import 'package:common_base/services.dart';
import 'package:common_base/storage.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:network/network.dart';
import 'package:tokens/tokens.dart';

/// DI модуля auth — один на все экраны входа. Скоуп считает ссылки:
/// старт, S0 и экраны S1 поднимают его по очереди и делят, дропается он
/// с закрытием последнего.
///
/// Из корневого скоупа берутся `RestClientService`, `LocalStorage`,
/// `SecureStorage`, `TokensService`, `AppUrlLauncher`, `Logger`, `AuthConfig`
/// (адреса — конфиг приложения) и слушатели входа `SessionOpenedListener`
/// (список собирает корень, D51).
class AuthDiModule extends BaseDiModule {
  const AuthDiModule();

  @override
  void initModule(GetIt getIt) {
    getIt
      ///
      /// Data
      ..registerFactory<AuthRemoteDataSource>(
        () => AuthRemoteDataSourceImpl(restClient: getIt<RestClientService>()),
      )
      ..registerFactory<AuthRepository>(
        () =>
            AuthRepositoryImpl(remoteDataSource: getIt<AuthRemoteDataSource>()),
      )
      ..registerFactory<ConsentRepository>(
        () => ConsentRepositoryImpl(storage: getIt<LocalStorage>()),
      )
      ..registerFactory<RegistrationDraftRepository>(
        () => RegistrationDraftRepositoryImpl(storage: getIt<SecureStorage>()),
      )
      ..registerFactory<Clock>(SystemClock.new)
      ..registerFactory<AuthLinks>(
        () => AuthLinksImpl(
          launcher: getIt<AppUrlLauncher>(),
          config: getIt<AuthConfig>(),
        ),
      )
      ///
      /// Domain
      ..registerFactory<SessionOpener>(
        () => SessionOpener(
          tokensService: getIt<TokensService>(),
          accounts: getIt<SessionAccountService>(),
          draftRepository: getIt<RegistrationDraftRepository>(),
          listeners: getIt<List<SessionOpenedListener>>(),
          logger: getIt<Logger>(),
        ),
      )
      ..registerFactory<ResolveStartTargetUseCase>(
        () => ResolveStartTargetUseCase(
          accounts: getIt<SessionAccountService>(),
          consentRepository: getIt<ConsentRepository>(),
          draftRepository: getIt<RegistrationDraftRepository>(),
          tokensService: getIt<TokensService>(),
          logger: getIt<Logger>(),
        ),
      )
      ..registerFactory<AcceptDisclaimerUseCase>(
        () => AcceptDisclaimerUseCase(
          consentRepository: getIt<ConsentRepository>(),
          clock: getIt<Clock>(),
          logger: getIt<Logger>(),
        ),
      )
      ..registerFactory<LoginUseCase>(
        () => LoginUseCase(
          repository: getIt<AuthRepository>(),
          sessionOpener: getIt<SessionOpener>(),
        ),
      )
      ..registerFactory<ReadRegistrationDraftUseCase>(
        () => ReadRegistrationDraftUseCase(
          draftRepository: getIt<RegistrationDraftRepository>(),
          logger: getIt<Logger>(),
        ),
      )
      ..registerFactory<RegisterUseCase>(
        () => RegisterUseCase(
          repository: getIt<AuthRepository>(),
          draftRepository: getIt<RegistrationDraftRepository>(),
          logger: getIt<Logger>(),
        ),
      )
      ..registerFactory<VerifyEmailUseCase>(
        () => VerifyEmailUseCase(
          repository: getIt<AuthRepository>(),
          sessionOpener: getIt<SessionOpener>(),
        ),
      )
      ..registerFactory<ResendCodeUseCase>(
        () => ResendCodeUseCase(repository: getIt<AuthRepository>()),
      )
      ..registerFactory<RequestPasswordResetUseCase>(
        () => RequestPasswordResetUseCase(repository: getIt<AuthRepository>()),
      )
      ///
      /// Presentation
      ..registerFactory<StartBloc>(
        () => StartBloc(resolveStartTarget: getIt<ResolveStartTargetUseCase>()),
      )
      ..registerFactory<DisclaimerBloc>(
        () =>
            DisclaimerBloc(acceptDisclaimer: getIt<AcceptDisclaimerUseCase>()),
      )
      ..registerFactory<LoginBloc>(
        () => LoginBloc(login: getIt<LoginUseCase>()),
      )
      ..registerFactory<RegisterBloc>(
        () => RegisterBloc(
          readDraft: getIt<ReadRegistrationDraftUseCase>(),
          register: getIt<RegisterUseCase>(),
        ),
      )
      ..registerFactoryParam<VerifyEmailBloc, VerifyEmailArgs, void>(
        (args, _) => VerifyEmailBloc(
          args: args,
          verifyEmail: getIt<VerifyEmailUseCase>(),
          resendCode: getIt<ResendCodeUseCase>(),
          clock: getIt<Clock>(),
        ),
      )
      ..registerFactoryParam<PasswordResetBloc, String, void>(
        (email, _) => PasswordResetBloc(
          email: email,
          requestReset: getIt<RequestPasswordResetUseCase>(),
          clock: getIt<Clock>(),
        ),
      );
  }
}
