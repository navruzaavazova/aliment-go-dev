import 'package:auth/di/auth_di_module.dart';
import 'package:auth/presentation/register/bloc/register_bloc.dart';
import 'package:auth/presentation/register/register_view.dart';
import 'package:auth/router/register_router.dart';
import 'package:common_base/bloc.dart';
import 'package:common_base/di.dart';
import 'package:flutter/widgets.dart';

/// Точка входа на S1.2 — единственное место экрана, где трогают DI-контейнер.
class RegisterScreen extends StatelessWidget {
  const RegisterScreen({
    required this.router,
    this.module = const AuthDiModule(),
    super.key,
  });

  final RegisterRouter router;
  final AuthDiModule module;

  @override
  Widget build(BuildContext context) => DiScopeWidget<AuthDiModule>(
    module: module,
    builder: (context, module) => BlocProvider<RegisterBloc>(
      create: (_) =>
          module.get<RegisterBloc>()..add(const RegisterStartedEvent()),
      child: RegisterView(router: router),
    ),
  );
}
