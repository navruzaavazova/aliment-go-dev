import 'package:auth/di/auth_di_module.dart';
import 'package:auth/presentation/verify_email/bloc/verify_email_bloc.dart';
import 'package:auth/presentation/verify_email/verify_email_args.dart';
import 'package:auth/presentation/verify_email/verify_email_view.dart';
import 'package:auth/router/verify_email_router.dart';
import 'package:common_base/bloc.dart';
import 'package:common_base/di.dart';
import 'package:flutter/widgets.dart';

/// Точка входа на S1.3 — единственное место экрана, где трогают
/// DI-контейнер. [args] уходят в блок параметром фабрики.
class VerifyEmailScreen extends StatelessWidget {
  const VerifyEmailScreen({
    required this.args,
    required this.router,
    this.module = const AuthDiModule(),
    super.key,
  });

  final VerifyEmailArgs args;
  final VerifyEmailRouter router;
  final AuthDiModule module;

  @override
  Widget build(BuildContext context) => DiScopeWidget<AuthDiModule>(
    module: module,
    builder: (context, module) => BlocProvider<VerifyEmailBloc>(
      // Отсчёт повтора стартует вместе с показом экрана.
      create: (_) =>
          module.get<VerifyEmailBloc>(param1: args)
            ..add(const VerifyEmailStartedEvent()),
      child: VerifyEmailView(router: router),
    ),
  );
}
