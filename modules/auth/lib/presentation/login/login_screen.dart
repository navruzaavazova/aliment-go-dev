import 'package:auth/di/auth_di_module.dart';
import 'package:auth/presentation/login/bloc/login_bloc.dart';
import 'package:auth/presentation/login/login_view.dart';
import 'package:auth/router/login_router.dart';
import 'package:common_base/bloc.dart';
import 'package:common_base/di.dart';
import 'package:flutter/widgets.dart';

/// Точка входа на S1.1 — единственное место экрана, где трогают DI-контейнер.
class LoginScreen extends StatelessWidget {
  const LoginScreen({
    required this.router,
    this.module = const AuthDiModule(),
    super.key,
  });

  final LoginRouter router;
  final AuthDiModule module;

  @override
  Widget build(BuildContext context) => DiScopeWidget<AuthDiModule>(
    module: module,
    builder: (context, module) => BlocProvider<LoginBloc>(
      create: (_) => module.get<LoginBloc>(),
      child: LoginView(router: router),
    ),
  );
}
