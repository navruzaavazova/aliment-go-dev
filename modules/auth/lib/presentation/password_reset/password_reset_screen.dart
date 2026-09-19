import 'package:auth/di/auth_di_module.dart';
import 'package:auth/presentation/password_reset/bloc/password_reset_bloc.dart';
import 'package:auth/presentation/password_reset/password_reset_view.dart';
import 'package:auth/router/password_reset_router.dart';
import 'package:common_base/bloc.dart';
import 'package:common_base/di.dart';
import 'package:flutter/widgets.dart';

/// Точка входа на S1.5 — единственное место экрана, где трогают
/// DI-контейнер. [email] — почта, введённая на входе.
class PasswordResetScreen extends StatelessWidget {
  const PasswordResetScreen({
    required this.email,
    required this.router,
    this.module = const AuthDiModule(),
    super.key,
  });

  final String email;
  final PasswordResetRouter router;
  final AuthDiModule module;

  @override
  Widget build(BuildContext context) => DiScopeWidget<AuthDiModule>(
    module: module,
    builder: (context, module) => BlocProvider<PasswordResetBloc>(
      create: (_) => module.get<PasswordResetBloc>(param1: email),
      child: PasswordResetView(router: router),
    ),
  );
}
