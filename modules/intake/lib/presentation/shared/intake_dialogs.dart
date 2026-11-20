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

  /// «Сменить статус производства?» — шаг 1 заполненной анкеты (D73).
  /// `true` — «Сменить»: скрытое сотрётся (D47); «Отмена» и системная
  /// «назад» — `false`, статус прежний. Тексты — черновики (⏳ Q55).
  static Future<bool> confirmStatusChange(BuildContext context) async {
    final locale = context.locale;

    final action = await ConfirmDialog(
      title: locale.intakeStatusChangeTitle,
      message: locale.intakeStatusChangeText,
      actionLabel: locale.intakeStatusChangeAction,
      secondaryLabel: locale.intakeStatusChangeCancel,
    ).show(context);

    return action == ConfirmDialogAction.primary;
  }

  /// «Сменить ответ?» — ответ о листе на шаге 1, когда после него что-то
  /// пройдено (D84). Текст и кнопки — строки смены статуса, заголовок —
  /// наш текст (⏳ Q83). `true` — «Сменить»; «Отмена» и системная «назад» —
  /// `false`, ответ прежний.
  static Future<bool> confirmWritAnswerChange(BuildContext context) async {
    final locale = context.locale;

    final action = await ConfirmDialog(
      title: locale.intakeWritAnswerChangeTitle,
      message: locale.intakeStatusChangeText,
      actionLabel: locale.intakeStatusChangeAction,
      secondaryLabel: locale.intakeStatusChangeCancel,
    ).show(context);

    return action == ConfirmDialogAction.primary;
  }

  /// «Удалить подачу?» (S4.5b-edit). `true` — «Удалить»; «Отмена»
  /// и системная «назад» — `false`.
  ///
  /// Тон `error` и `primaryGlow` — из кита: в макете иконка `delete`
  /// и кнопка без свечения (⏳ дизайнеру, AG-0019).
  static Future<bool> confirmSubmissionDelete(
    BuildContext context, {
    required String title,
  }) async {
    final locale = context.locale;

    final action = await ConfirmDialog(
      tone: ConfirmDialogTone.error,
      title: locale.intakeSubmissionDeleteTitle,
      message: locale.intakeSubmissionDeleteText(title),
      actionLabel: locale.intakeSubmissionDeleteAction,
      secondaryLabel: locale.intakeSubmissionDeleteCancel,
    ).show(context);

    return action == ConfirmDialogAction.primary;
  }

  /// «Удалить подачу?» из «Мои подачи» (SPEC AG-0023 §6): документ [title]
  /// от [submittedAt]; [hasExitInPlan] — добавляется фраза про жалобу
  /// в плане. `true` — «Удалить».
  static Future<bool> confirmCaseSubmissionDelete(
    BuildContext context, {
    required String title,
    required DateTime submittedAt,
    required bool hasExitInPlan,
  }) async {
    final locale = context.locale;
    final text = locale.intakeSubmissionCaseDeleteText(
      title,
      AppDateFormat.date(submittedAt, Localizations.localeOf(context)),
    );

    final action = await ConfirmDialog(
      tone: ConfirmDialogTone.error,
      title: locale.intakeSubmissionDeleteTitle,
      message: hasExitInPlan
          ? '$text ${locale.intakeSubmissionCaseDeleteExitText}'
          : text,
      actionLabel: locale.intakeSubmissionDeleteAction,
      secondaryLabel: locale.intakeSubmissionDeleteCancel,
    ).show(context);

    return action == ConfirmDialogAction.primary;
  }
}
