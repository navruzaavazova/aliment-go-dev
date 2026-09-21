import 'dart:async';

import 'package:auth/auth.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/routes/app_router.dart';

/// Переходы с S1.4 — точки невозврата: стек собирается заново.
///
/// Под анкетой остаётся список дел: сессия после подтверждения жива, гвард
/// пропускает, а «назад» ведёт туда, где человек будет работать дальше.
class AccountCreatedRouterImpl implements AccountCreatedRouter {
  const AccountCreatedRouterImpl();

  @override
  void goToIntake(BuildContext context) => unawaited(
    context.router.replaceAll(<PageRouteInfo>[
      const CasesStubRoute(),
      const IntakeFlowRoute(),
    ]),
  );
}
