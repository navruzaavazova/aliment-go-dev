import 'package:common_base/localization.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_kit/ui_kit.dart';

/// Что выбрали на стене аккаунта.
enum AccountWallChoice {
  /// «Создать аккаунт» — регистрация S1.2.
  createAccount,

  /// «У меня уже есть аккаунт» — вход S1.1.
  haveAccount,
}

/// Диалоги S5 с текстами из словаря. Показывает их роутер экрана
/// (`docs/code_rules/navigation.md`, «Диалоги через роутер»).
abstract final class SituationDialogs {
  /// S5-guest «Нужен аккаунт» (SPEC модуля 04 §4): модальный, скрим не
  /// закрывает, системная «назад» и крестик закрывают без выбора — `null`,
  /// человек остаётся на S5 с введённым. Крестик — выход там, где системной
  /// «назад» нет (iOS, AG-0016).
  static Future<AccountWallChoice?> showAccountWall(
    BuildContext context,
  ) async {
    final locale = context.locale;

    final action = await ConfirmDialog(
      tone: ConfirmDialogTone.account,
      title: locale.situationWallTitle,
      message: locale.situationWallText,
      actionLabel: locale.situationWallCreateAccount,
      secondaryLabel: locale.commonHaveAccount,
      secondaryStyle: ConfirmSecondaryStyle.button,
      backBehavior: ConfirmBackBehavior.dismiss,
      showClose: true,
      closeSemanticsLabel: locale.situationWallClose,
    ).show(context);

    return switch (action) {
      ConfirmDialogAction.primary => AccountWallChoice.createAccount,
      ConfirmDialogAction.secondary => AccountWallChoice.haveAccount,
      null => null,
    };
  }
}
