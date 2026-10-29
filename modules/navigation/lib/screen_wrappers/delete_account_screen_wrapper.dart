import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/router_impls/delete_account_router_impl.dart';
import 'package:profile/profile.dart';

/// Враппер шага 2 удаления аккаунта. [email] — для «Забыли пароль?».
@RoutePage()
class DeleteAccountScreenWrapper extends StatelessWidget {
  const DeleteAccountScreenWrapper({required this.email, super.key});

  final String email;

  @override
  Widget build(BuildContext context) => DeleteAccountScreen(
    email: email,
    router: const DeleteAccountRouterImpl(),
  );
}
