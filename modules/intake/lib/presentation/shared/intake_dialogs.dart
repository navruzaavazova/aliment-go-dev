import 'package:common_base/localization.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_kit/ui_kit.dart';

/// Диалоги анкеты с текстами из словаря. Показывает их реализация роутера
/// (`docs/code_rules/navigation.md`, «Диалоги через роутер»).
abstract final class IntakeDialogs {
  /// «Дело удалено» — дело удалили на другом устройстве, анкета
  /// закрывается. Итог, который уводит с экрана, — законное место диалога
  /// (design.md §4). Выход один; системная «назад» значит то же.
  static Future<void> showCaseGone(BuildContext context) async {
    final locale = context.locale;

    await ConfirmDialog(
      tone: ConfirmDialogTone.error,
      title: locale.intakeCaseGoneTitle,
      message: locale.intakeCaseGoneText,
      actionLabel: locale.intakeCaseGoneAction,
    ).show(context);
  }
}
