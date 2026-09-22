import 'dart:async';

import 'package:auth/auth.dart';
import 'package:auto_route/auto_route.dart';
import 'package:navigation/routes/app_router.dart';

/// Выходы из входа по [AuthExit] (D51) — общие для S1.1–S1.3.
///
/// [AuthExit.back] ведёт на S5 со стены аккаунта: S5 жив в стеке, текст
/// в памяти, — стек снимается до него. S5 в стеке нет (например, конец
/// сессии перестроил стек) — как [AuthExit.home]: на список дел.
extension AuthExits on StackRouter {
  /// Вход удался.
  void finishAuth(AuthExit exit) {
    if (exit == AuthExit.back && _has(SituationRoute.name)) {
      popUntilRouteWithName(SituationRoute.name);

      return;
    }

    unawaited(replaceAll(<PageRouteInfo>[const CasesStubRoute()]));
  }

  /// На вход с той же целью: вход в стеке — снять всё над ним; нет
  /// (регистрацию открыли со стены) — открыть его поверх S5.
  void backToLogin(AuthExit exit) {
    if (_has(LoginRoute.name)) {
      popUntilRouteWithName(LoginRoute.name);

      return;
    }

    if (exit == AuthExit.back && _has(SituationRoute.name)) {
      popUntilRouteWithName(SituationRoute.name);
      unawaited(push(LoginRoute(exit: exit)));

      return;
    }

    unawaited(
      replaceAll(<PageRouteInfo>[const CasesStubRoute(), LoginRoute()]),
    );
  }

  bool _has(String name) => stackData.any((route) => route.name == name);
}
