import 'package:flutter/material.dart';
import 'package:ui_kit/buttons/app_button.dart';
import 'package:ui_kit/sheets/sheet_frame.dart';

/// Чем закрыли [ActionSheet].
enum ActionSheetAction {
  /// Главная кнопка.
  primary,

  /// Вторая кнопка.
  secondary,
}

/// Модальный лист снизу с выбором из двух действий (AG-0017, кадр
/// «Готово N из M»): заголовок, пояснение, крестик, слот [child] под
/// содержимое, главная кнопка `primaryGlow` и вторая `secondary`.
///
/// Законен, когда действие нельзя выполнить как есть и пользователь выбирает
/// путь: «Скачать готовые» или «Дозаполнить». Итог уже случившегося — не
/// лист, а `Toast` или `ConfirmDialog`.
///
/// Как виджет — сам лист (галерея, снимки). Показ — `ActionSheet(…).show(context)`:
/// скрим на весь экран, тап по скриму, крестик и системная «назад» закрывают
/// с `null`.
class ActionSheet extends StatelessWidget {
  const ActionSheet({
    required this.title,
    required this.primaryLabel,
    required this.secondaryLabel,
    required this.closeSemanticsLabel,
    this.message,
    this.child,
    this.primaryIcon,
    this.onPrimary,
    this.onSecondary,
    this.onClose,
    super.key,
  });

  static const double _childGap = 14;
  static const double _buttonsGap = 10;

  final String title;

  /// Пояснение под заголовком.
  final String? message;

  /// Содержимое между шапкой и кнопками: список того, что не войдёт.
  final Widget? child;

  final String primaryLabel;
  final IconData? primaryIcon;

  /// Нажатие главной кнопки. При показе через [show] лист после него
  /// закрывается сам с [ActionSheetAction.primary].
  final VoidCallback? onPrimary;

  final String secondaryLabel;

  /// Как [onPrimary], итог [ActionSheetAction.secondary].
  final VoidCallback? onSecondary;

  /// Крестик; при показе лист закрывается сам с `null`.
  final VoidCallback? onClose;

  /// Что делает крестик — для скринридера.
  final String closeSemanticsLabel;

  /// Показывает лист поверх приложения и ждёт выбора. `null` — закрыли
  /// крестиком, тапом по скриму или системной «назад».
  Future<ActionSheetAction?> show(BuildContext context) =>
      SheetFrame.show<ActionSheetAction>(
        context,
        builder: (sheetContext) {
          void close(ActionSheetAction? action, VoidCallback? callback) {
            callback?.call();
            Navigator.of(sheetContext).pop(action);
          }

          return ActionSheet(
            title: title,
            message: message,
            primaryLabel: primaryLabel,
            primaryIcon: primaryIcon,
            onPrimary: () => close(ActionSheetAction.primary, onPrimary),
            secondaryLabel: secondaryLabel,
            onSecondary: () => close(ActionSheetAction.secondary, onSecondary),
            onClose: () => close(null, onClose),
            closeSemanticsLabel: closeSemanticsLabel,
            child: child,
          );
        },
      );

  @override
  Widget build(BuildContext context) {
    final content = child;

    return SheetFrame(
      title: title,
      message: message,
      onClose: onClose,
      closeSemanticsLabel: closeSemanticsLabel,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (content != null) ...<Widget>[
            content,
            const SizedBox(height: _childGap),
          ],
          AppButton(
            label: primaryLabel,
            onTap: onPrimary,
            leading: primaryIcon,
            variant: ButtonVariant.primaryGlow,
          ),
          const SizedBox(height: _buttonsGap),
          AppButton(
            label: secondaryLabel,
            onTap: onSecondary,
            variant: ButtonVariant.secondary,
          ),
        ],
      ),
    );
  }
}
