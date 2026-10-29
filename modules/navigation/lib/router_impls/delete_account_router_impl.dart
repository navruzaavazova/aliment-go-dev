import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:common_base/localization.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/routes/app_router.dart';
import 'package:profile/profile.dart';
import 'package:ui_kit/ui_kit.dart';

/// Переходы с шага 2 удаления аккаунта (D71).
class DeleteAccountRouterImpl implements DeleteAccountRouter {
  const DeleteAccountRouterImpl();

  /// `pop`, а не `maybePop`: у шага 2 `PopScope(canPop: false)`, и `maybePop`
  /// снова спросил бы экран — «назад» по кругу. Решение о выходе уже принял
  /// блок: во время отправки он закрыть не даёт.
  @override
  void close(BuildContext context) => context.router.pop();

  /// S1.5 поверх шага 2: после письма она снимает себя и возвращает сюда.
  @override
  void openPasswordReset(BuildContext context, {required String email}) =>
      unawaited(context.router.push(PasswordResetRoute(email: email)));

  /// Гостевой пустой S2 без S0 — согласие на устройстве осталось. Тост
  /// встаёт в корневой оверлей до смены стека: экран под ним снимается,
  /// а оверлей навигатора остаётся.
  @override
  void toGuestHomeAfterDelete(BuildContext context) {
    Toast(
      icon: AlgIcons.checkCircle,
      tone: ToastTone.success,
      text: context.locale.profileDeleted,
    ).show(context);
    unawaited(context.router.replaceAll(<PageRouteInfo>[const CasesRoute()]));
  }
}
