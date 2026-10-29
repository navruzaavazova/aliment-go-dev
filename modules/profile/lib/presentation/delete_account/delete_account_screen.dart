import 'package:common_base/bloc.dart';
import 'package:common_base/di.dart';
import 'package:flutter/widgets.dart';
import 'package:profile/di/profile_di_module.dart';
import 'package:profile/presentation/delete_account/bloc/delete_account_bloc.dart';
import 'package:profile/presentation/delete_account/delete_account_view.dart';
import 'package:profile/router/delete_account_router.dart';

/// Точка входа шага 2 удаления аккаунта — единственное место экрана, где
/// трогают DI. [email] — для «Забыли пароль?».
class DeleteAccountScreen extends StatelessWidget {
  const DeleteAccountScreen({
    required this.email,
    required this.router,
    this.module = const ProfileDiModule(),
    super.key,
  });

  final String email;
  final DeleteAccountRouter router;
  final ProfileDiModule module;

  @override
  Widget build(BuildContext context) => DiScopeWidget<ProfileDiModule>(
    module: module,
    builder: (context, module) => BlocProvider<DeleteAccountBloc>(
      create: (_) => module.get<DeleteAccountBloc>(param1: email),
      child: DeleteAccountView(router: router),
    ),
  );
}
