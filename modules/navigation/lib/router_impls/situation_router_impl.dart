import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/routes/app_router.dart';
import 'package:situation/situation.dart';

/// Переходы с S5.
class SituationRouterImpl implements SituationRouter {
  const SituationRouterImpl();

  @override
  void goBack(BuildContext context) => unawaited(context.router.maybePop());

  /// Ход запущен — стек схлопывается до `[список дел, S6]`: анкета и S5
  /// снимаются, «назад» с S6 не ведёт в пустую ситуацию (текст уже в деле).
  @override
  void openTurn(
    BuildContext context, {
    required String caseId,
    required String turnId,
  }) => unawaited(
    context.router.root.replaceAll(<PageRouteInfo>[
      const CasesStubRoute(),
      TurnStubRoute(caseId: caseId, turnId: turnId),
    ]),
  );

  /// Стена аккаунта: «Создать аккаунт» — S1.2, «У меня уже есть аккаунт» —
  /// S1.1, поверх S5. После входа — список дел (D43); возврат ровно на S5 —
  /// AG-0012. «Назад» (`null`) — остаёмся на S5.
  @override
  Future<AccountWallChoice?> showAccountWall(BuildContext context) async {
    final choice = await SituationDialogs.showAccountWall(context);
    if (!context.mounted) return choice;

    switch (choice) {
      case AccountWallChoice.createAccount:
        unawaited(context.router.root.push(const RegisterRoute()));
      case AccountWallChoice.haveAccount:
        unawaited(context.router.root.push(const LoginRoute()));
      case null:
        break;
    }

    return choice;
  }
}
