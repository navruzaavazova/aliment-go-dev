import 'package:auth/auth.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/router_impls/account_created_router_impl.dart';

/// Враппер S1.4 — «Аккаунт готов».
@RoutePage()
class AccountCreatedScreenWrapper extends StatelessWidget {
  const AccountCreatedScreenWrapper({super.key});

  @override
  Widget build(BuildContext context) =>
      const AccountCreatedScreen(router: AccountCreatedRouterImpl());
}
