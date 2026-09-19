import 'package:auth/di/auth_di_module.dart';
import 'package:auth/domain/services/auth_links.dart';
import 'package:auth/presentation/disclaimer/bloc/disclaimer_bloc.dart';
import 'package:auth/presentation/login/bloc/login_bloc.dart';
import 'package:auth/presentation/password_reset/bloc/password_reset_bloc.dart';
import 'package:auth/presentation/register/bloc/register_bloc.dart';
import 'package:auth/presentation/start/bloc/start_bloc.dart';
import 'package:auth/presentation/verify_email/bloc/verify_email_bloc.dart';
import 'package:auth/presentation/verify_email/verify_email_args.dart';
import 'package:common_base/di.dart';

import 'auth_mocks.dart';

/// DI-модуль экранов входа для тестов: юзкейсы и сервисы — моки из
/// [AuthMocks], блоки настоящие. Экраны получают его через параметр `module`.
class AuthTestDiModule extends AuthDiModule {
  const AuthTestDiModule(this.mocks);

  final AuthMocks mocks;

  @override
  void initModule(GetIt getIt) {
    getIt
      ..registerFactory<AuthLinks>(() => mocks.links)
      ..registerFactory<StartBloc>(
        () => StartBloc(resolveStartTarget: mocks.resolveStartTarget),
      )
      ..registerFactory<DisclaimerBloc>(
        () => DisclaimerBloc(acceptDisclaimer: mocks.acceptDisclaimer),
      )
      ..registerFactory<LoginBloc>(() => LoginBloc(login: mocks.login))
      ..registerFactory<RegisterBloc>(
        () =>
            RegisterBloc(readDraft: mocks.readDraft, register: mocks.register),
      )
      ..registerFactoryParam<VerifyEmailBloc, VerifyEmailArgs, void>(
        (args, _) => VerifyEmailBloc(
          args: args,
          verifyEmail: mocks.verifyEmail,
          resendCode: mocks.resendCode,
          clock: mocks.clock,
        ),
      )
      ..registerFactoryParam<PasswordResetBloc, String, void>(
        (email, _) => PasswordResetBloc(
          email: email,
          requestReset: mocks.requestReset,
          clock: mocks.clock,
        ),
      );
  }
}
