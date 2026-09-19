import 'package:auth/di/auth_di_module.dart';
import 'package:auth/domain/services/auth_links.dart';
import 'package:auth/presentation/disclaimer/bloc/disclaimer_bloc.dart';
import 'package:auth/presentation/disclaimer/disclaimer_view.dart';
import 'package:auth/router/disclaimer_router.dart';
import 'package:common_base/bloc.dart';
import 'package:common_base/di.dart';
import 'package:flutter/widgets.dart';

/// Точка входа на S0 — единственное место экрана, где трогают DI-контейнер.
class DisclaimerScreen extends StatelessWidget {
  const DisclaimerScreen({
    required this.router,
    this.module = const AuthDiModule(),
    super.key,
  });

  final DisclaimerRouter router;
  final AuthDiModule module;

  @override
  Widget build(BuildContext context) => DiScopeWidget<AuthDiModule>(
    module: module,
    builder: (context, module) => BlocProvider<DisclaimerBloc>(
      create: (_) => module.get<DisclaimerBloc>(),
      child: DisclaimerView(router: router, links: module.get<AuthLinks>()),
    ),
  );
}
