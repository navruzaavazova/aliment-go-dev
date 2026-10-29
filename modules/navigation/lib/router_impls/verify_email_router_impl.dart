import 'dart:async';

import 'package:auth/auth.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/router_impls/auth_exits.dart';
import 'package:navigation/routes/app_router.dart';

/// Переходы с S1.3. [exit] — куда после подтверждения (D51).
class VerifyEmailRouterImpl implements VerifyEmailRouter {
  const VerifyEmailRouterImpl({this.exit = AuthExit.home});

  final AuthExit exit;

  /// «Назад» возвращает на предыдущий экран — S1.2 с полями или вход.
  @override
  void close(BuildContext context) => unawaited(context.router.maybePop());

  /// Верный код — S1.4, и назад с неё пути нет (SPEC §2): стек входа
  /// собирается заново, чтобы под S1.4 не осталось ни регистрации, ни кода.
  /// Вход под ней остаётся на случай выхода из аккаунта до первого дела.
  ///
  /// Со стены аккаунта S1.4 пропускается — сразу S5 с текстом: S1.4 зовёт
  /// заполнять анкету, а она уже заполнена (D51). С профиля — так же,
  /// сразу на S11 (D71).
  @override
  void goToAccountCreated(BuildContext context) {
    if (exit != AuthExit.home) {
      context.router.finishAuth(exit);

      return;
    }

    unawaited(
      context.router.replaceAll(<PageRouteInfo>[
        LoginRoute(),
        const AccountCreatedRoute(),
      ]),
    );
  }

  @override
  Future<MailFailedChoice> showMailFailed(BuildContext context) async {
    final choice = await AuthDialogs.showMailFailed(context);

    if (choice == MailFailedChoice.backToLogin && context.mounted) {
      context.router.backToLogin(exit);
    }

    return choice;
  }
}
