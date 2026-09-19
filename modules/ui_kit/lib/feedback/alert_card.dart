import 'package:flutter/material.dart';
import 'package:ui_kit/buttons/app_button.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Тон карточки-предупреждения.
///
/// `warning` объявлен в ките, но образца нет — в код не попал.
enum AlertTone {
  /// Тупик, из которого есть выход: состояние `stop`.
  error,
}

/// Карточка с объяснением и двумя действиями — прямо в потоке экрана.
///
/// Не модальный диалог: решение принимают на месте. В alimentgo — только
/// состояние `stop`, и у него всегда два выхода (SPEC §7, правило 5), поэтому
/// оба действия обязательны.
class AlertCard extends StatelessWidget {
  const AlertCard({
    required this.icon,
    required this.title,
    required this.text,
    required this.primaryLabel,
    required this.onPrimary,
    required this.secondaryLabel,
    required this.onSecondary,
    this.tone = AlertTone.error,
    super.key,
  });

  /// Радиус карточки — своя величина кита.
  static const double _radius = 18;

  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: 16,
    vertical: 15,
  );

  static const double _gap = 10;
  static const double _actionsGap = 8;
  static const double _actionsTopGap = 13;
  static const double _iconSize = 20;

  final IconData icon;
  final String title;
  final String text;

  final String primaryLabel;
  final VoidCallback onPrimary;

  final String secondaryLabel;
  final VoidCallback onSecondary;

  final AlertTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final toneColor = switch (tone) {
      AlertTone.error => colors.error,
    };

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.tintOf(toneColor),
        borderRadius: BorderRadius.circular(_radius),
        border: Border.all(color: colors.borderOf(toneColor)),
      ),
      child: Padding(
        padding: _padding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(icon, size: _iconSize, color: toneColor),
                const SizedBox(width: _gap),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        title,
                        style: AlgTypography.rowStrong.copyWith(
                          color: colors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        text,
                        style: AlgTypography.secondary.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: _actionsTopGap),
            _AlertActions(
              primary: AppButton(
                label: primaryLabel,
                onTap: onPrimary,
                size: ButtonSize.sm46,
              ),
              secondary: AppButton(
                label: secondaryLabel,
                onTap: onSecondary,
                variant: ButtonVariant.secondary,
                size: ButtonSize.sm46,
              ),
              labels: <String>[primaryLabel, secondaryLabel],
            ),
          ],
        ),
      ),
    );
  }
}

/// Два действия карточки: рядом, пока обе подписи помещаются в половину
/// ширины, иначе — друг под другом во всю ширину.
///
/// Кнопка кита однострочная и длинную подпись обрезает многоточием; при
/// крупном системном шрифте «Изменить факты» в половине карточки теряла
/// половину слова. Столбик честнее обрезки: действие читается целиком.
class _AlertActions extends StatelessWidget {
  const _AlertActions({
    required this.primary,
    required this.secondary,
    required this.labels,
  });

  /// Поле от подписи до края кнопки, ниже которого подпись считается
  /// не поместившейся.
  static const double _labelInset = 12;

  final Widget primary;
  final Widget secondary;
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    final textScaler = MediaQuery.textScalerOf(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final half = (constraints.maxWidth - AlertCard._actionsGap) / 2;
        final fits = labels.every(
          (label) => _labelWidth(label, textScaler) + _labelInset * 2 <= half,
        );

        if (fits) {
          return Row(
            children: <Widget>[
              Expanded(child: primary),
              const SizedBox(width: AlertCard._actionsGap),
              Expanded(child: secondary),
            ],
          );
        }

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            primary,
            const SizedBox(height: AlertCard._actionsGap),
            secondary,
          ],
        );
      },
    );
  }

  static double _labelWidth(String label, TextScaler textScaler) {
    final painter = TextPainter(
      text: TextSpan(text: label, style: ButtonSize.sm46.textStyle),
      textDirection: TextDirection.ltr,
      textScaler: textScaler,
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();

    return width;
  }
}
