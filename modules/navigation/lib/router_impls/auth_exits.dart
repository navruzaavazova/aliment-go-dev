import 'dart:async';

import 'package:auth/auth.dart';
import 'package:auto_route/auto_route.dart';
import 'package:navigation/routes/app_router.dart';

/// Выходы из входа по [AuthExit] (D51) — общие для S1.1–S1.3.
///
/// [AuthExit.back] ведёт на S5 со стены аккаунта: S5 жив в стеке, текст
/// в памяти, — стек снимается до него. [AuthExit.profile] — так же на S11,
/// откуда гость пошёл входить (D71). Экрана цели в стеке нет (например,
/// конец сессии перестроил стек) — как [AuthExit.home]: на список дел.
extension AuthExits on StackRouter {
  /// Вход удался.
  void finishAuth(AuthExit exit) {
    final target = _targetOf(exit);
    if (target != null && _has(target)) {
      popUntilRouteWithName(target);

      return;
    }

    unawaited(replaceAll(<PageRouteInfo>[const CasesRoute()]));
  }

  /// На вход с той же целью: вход в стеке — снять всё над ним; нет
  /// (регистрацию открыли со стены) — открыть его поверх S5.
  void backToLogin(AuthExit exit) {
    if (_has(LoginRoute.name)) {
      popUntilRouteWithName(LoginRoute.name);

      return;
    }

    final target = _targetOf(exit);
    if (target != null && _has(target)) {
      popUntilRouteWithName(target);
      unawaited(push(LoginRoute(exit: exit)));

      return;
    }

    unawaited(replaceAll(<PageRouteInfo>[const CasesRoute(), LoginRoute()]));
  }

  bool _has(String name) => stackData.any((route) => route.name == name);

  /// Экран, на который возвращает цель; `null` — список дел.
  static String? _targetOf(AuthExit exit) => switch (exit) {
    AuthExit.home => null,
    AuthExit.back => SituationRoute.name,
    AuthExit.profile => ProfileRoute.name,
  };
}
