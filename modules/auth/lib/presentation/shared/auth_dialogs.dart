import 'package:common_base/localization.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_kit/ui_kit.dart';

/// Что выбрали в диалоге «Письмо не отправилось».
enum MailFailedChoice {
  /// «Попробовать ещё раз» — диалог закрыт, человек остаётся на экране.
  retry,

  /// «Вернуться ко входу» — ссылкой или системной «назад».
  backToLogin,
}

/// Диалоги результата входа (SPEC §3 S1.5, §4) с текстами из словаря.
///
/// Показывает их роутер экрана (`docs/code_rules/navigation.md`, «Диалоги
/// через роутер»): модуль отдаёт готовый диалог и выбор, а куда вести после
/// выбора, решает реализация роутера.
abstract final class AuthDialogs {
  /// S1.5-ok «Ссылка отправлена». Выход один — ко входу; системная «назад»
  /// значит то же (⏳ дизайнер №35), поэтому выбора нет.
  static Future<void> showLinkSent(
    BuildContext context, {
    required String email,
  }) async {
    final locale = context.locale;

    await ConfirmDialog(
      tone: ConfirmDialogTone.success,
      title: locale.authLinkSentTitle,
      message: locale.authLinkSentText(email),
      actionLabel: locale.authLinkSentAction,
    ).show(context);
  }

  /// S1.5-err «Письмо не отправилось» — и то же, когда не ушло письмо
  /// с кодом при регистрации, повторе кода и входе (⏳ дизайнер №38).
  static Future<MailFailedChoice> showMailFailed(BuildContext context) async {
    final locale = context.locale;

    final action = await ConfirmDialog(
      tone: ConfirmDialogTone.error,
      title: locale.authMailFailedTitle,
      message: locale.authMailFailedText,
      actionLabel: locale.authMailFailedRetry,
      secondaryLabel: locale.authMailFailedBack,
    ).show(context);

    // Системная «назад» у диалога со ссылкой — это ссылка (SPEC §4);
    // `null` — диалог сняли снаружи, человек остаётся на экране.
    return action == ConfirmDialogAction.secondary
        ? MailFailedChoice.backToLogin
        : MailFailedChoice.retry;
  }
}
