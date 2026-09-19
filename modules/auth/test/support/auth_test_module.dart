import 'package:auth/di/auth_di_module.dart';
import 'package:auth/domain/services/auth_links.dart';
import 'package:auth/domain/services/clock.dart';
import 'package:auth/domain/usecases/accept_disclaimer_use_case.dart';
import 'package:auth/domain/usecases/resolve_start_target_use_case.dart';
import 'package:auth/presentation/disclaimer/bloc/disclaimer_bloc.dart';
import 'package:auth/presentation/start/bloc/start_bloc.dart';
import 'package:common_base/di.dart';

/// DI-модуль экранов входа для тестов: юзкейсы и сервисы — моки,
/// блоки настоящие. Экраны получают его через параметр `module`.
class AuthTestDiModule extends AuthDiModule {
  const AuthTestDiModule({
    required this.resolveStartTarget,
    required this.acceptDisclaimer,
    required this.links,
    required this.clock,
  });

  final ResolveStartTargetUseCase resolveStartTarget;
  final AcceptDisclaimerUseCase acceptDisclaimer;
  final AuthLinks links;
  final Clock clock;

  @override
  void initModule(GetIt getIt) {
    getIt
      ..registerFactory<AuthLinks>(() => links)
      ..registerFactory<StartBloc>(
        () => StartBloc(resolveStartTarget: resolveStartTarget),
      )
      ..registerFactory<DisclaimerBloc>(
        () => DisclaimerBloc(acceptDisclaimer: acceptDisclaimer),
      );
  }
}
