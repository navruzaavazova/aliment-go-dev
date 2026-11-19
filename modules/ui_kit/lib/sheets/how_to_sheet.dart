import 'package:flutter/material.dart';
import 'package:ui_kit/buttons/app_button.dart';
import 'package:ui_kit/sheets/sheet_frame.dart';
import 'package:ui_kit/theme/alg_icons.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Содержимое шита пошаговой инструкции клиента (SPEC AG-0047 §3) — тело
/// `SheetFrame`: шаги с номерами в круге, цитаты под шагами, нейтральная
/// строка-совет с `mail` и кнопка сайта `primary lg54` внизу.
///
/// Снимков сайта нет: они устареют при первой переделке сайта. Длинный
/// текст прокручивается вместе с листом (`SheetFrame`).
class HowToSheet extends StatelessWidget {
  const HowToSheet({
    required this.steps,
    this.note,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  static const double _numberSize = 20;
  static const double _numberGap = 10;
  static const double _stepGap = 14;
  static const double _quoteGap = 10;
  static const double _noteIconSize = 18;
  static const double _actionGap = 18;

  final List<HowToSheetStep> steps;

  /// Совет под шагами — «В любом случае в обращении указывайте…».
  final String? note;

  /// Кнопка сайта; без [onAction] не рисуется.
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Лист поверх приложения: шапка [title] · [subtitle], крестик, это тело.
  /// [onAction] не закрывает лист: человек вернётся к инструкции с сайта.
  Future<void> show(
    BuildContext context, {
    required String title,
    required String closeSemanticsLabel,
    String? subtitle,
  }) => SheetFrame.show<void>(
    context,
    builder: (sheetContext) => SheetFrame(
      title: title,
      message: subtitle,
      closeSemanticsLabel: closeSemanticsLabel,
      onClose: () => Navigator.of(sheetContext).pop(),
      child: this,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final advice = note;
    final action = actionLabel;
    final onActionTap = onAction;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final (index, step) in steps.indexed) ...<Widget>[
          if (index > 0) const SizedBox(height: _stepGap),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              ExcludeSemantics(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.containerHigh,
                    shape: BoxShape.circle,
                  ),
                  child: SizedBox.square(
                    dimension: _numberSize,
                    child: Center(
                      child: Text(
                        '${index + 1}',
                        style: AlgTypography.chipSm.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: _numberGap),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    // Номер в круге скрыт от диктора — он читается здесь:
                    // «1. Зайдите…» (ревью AG-0047).
                    Semantics(
                      label: '${index + 1}. ${step.text}',
                      excludeSemantics: true,
                      child: Text(
                        step.text,
                        style: AlgTypography.row.copyWith(
                          color: colors.onSurface,
                        ),
                      ),
                    ),
                    if (step.quote case final quote?) ...<Widget>[
                      const SizedBox(height: _quoteGap),
                      quote,
                    ],
                  ],
                ),
              ),
            ],
          ),
        ],
        if (advice != null) ...<Widget>[
          const SizedBox(height: _stepGap),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              ExcludeSemantics(
                child: SizedBox(
                  width: _numberSize,
                  child: Icon(
                    AlgIcons.mail,
                    size: _noteIconSize,
                    color: colors.onSurfaceMuted,
                  ),
                ),
              ),
              const SizedBox(width: _numberGap),
              Expanded(
                child: Text(
                  advice,
                  style: AlgTypography.caption.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ],
        if (action != null && onActionTap != null) ...<Widget>[
          const SizedBox(height: _actionGap),
          AppButton(label: action, onTap: onActionTap),
        ],
      ],
    );
  }
}

/// Шаг шита инструкции: текст и, под ним, необязательная цитата
/// (`CopyQuote`).
class HowToSheetStep {
  const HowToSheetStep({required this.text, this.quote});

  final String text;
  final Widget? quote;
}
