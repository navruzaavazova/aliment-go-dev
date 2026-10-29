import 'package:common_base/bloc.dart';
import 'package:common_base/di.dart';
import 'package:flutter/widgets.dart';
import 'package:profile/di/profile_di_module.dart';
import 'package:profile/presentation/profile/bloc/profile_bloc.dart';
import 'package:profile/presentation/profile/profile_view.dart';
import 'package:profile/router/profile_router.dart';

/// Точка входа профиля S11 — единственное место экрана, где трогают DI.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    required this.router,
    this.module = const ProfileDiModule(),
    super.key,
  });

  final ProfileRouter router;
  final ProfileDiModule module;

  @override
  Widget build(BuildContext context) => DiScopeWidget<ProfileDiModule>(
    module: module,
    builder: (context, module) => BlocProvider<ProfileBloc>(
      create: (_) => module.get<ProfileBloc>()..add(const ProfileRequested()),
      child: ProfileView(router: router),
    ),
  );
}
