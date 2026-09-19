import 'package:auth/di/auth_di_module.dart';
import 'package:auth/presentation/start/bloc/start_bloc.dart';
import 'package:auth/presentation/start/start_view.dart';
import 'package:auth/router/start_router.dart';
import 'package:common_base/bloc.dart';
import 'package:common_base/di.dart';
import 'package:flutter/widgets.dart';

/// Точка входа на старт — единственное место экрана, где трогают
/// DI-контейнер. Скоуп общий со всеми экранами входа (`AuthDiModule`).
class StartScreen extends StatelessWidget {
  const StartScreen({
    required this.router,
    this.module = const AuthDiModule(),
    super.key,
  });

  final StartRouter router;
  final AuthDiModule module;

  @override
  Widget build(BuildContext context) => DiScopeWidget<AuthDiModule>(
    module: module,
    builder: (context, module) => BlocProvider<StartBloc>(
      create: (_) => module.get<StartBloc>()..add(const StartRequestedEvent()),
      child: StartView(router: router),
    ),
  );
}
