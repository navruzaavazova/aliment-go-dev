import 'package:flutter/material.dart';
import 'package:ui_kit/buttons/app_button.dart';
import 'package:ui_kit/buttons/button_pair.dart';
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
///
/// Кнопки — `primary sm46` и `secondary sm46`, как в ките Olamiz. В SPEC §4
/// таких сочетаний нет (`primary lg54`, `secondary md50`): отклонение отдано
/// на сверку дизайнеру (⏳ Q24, `tokens-diff.md` AG-0005).
class AlertCard extends StatelessWidget {
  const AlertCard({
    required this.icon,
    required this.title,
    required this.text,
    required this.primaryLabel,
    required this.onPrimary,
    this.secondaryLabel,
    this.onSecondary,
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
  static const double _actionsTopGap = 13;
  static const double _iconSize = 20;

  final IconData icon;
  final String title;
  final String text;

  final String primaryLabel;
  final VoidCallback onPrimary;

  /// Второй выход; `null` — одна кнопка: «Изменить ответ» у завершённого
  /// дела не показывается (AG-0031).
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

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
            if (secondaryLabel case final secondary?)
              ButtonPair(
                start: AppButton(
                  label: primaryLabel,
                  onTap: onPrimary,
                  size: ButtonSize.sm46,
                ),
                end: AppButton(
                  label: secondary,
                  onTap: onSecondary,
                  variant: ButtonVariant.secondary,
                  size: ButtonSize.sm46,
                ),
              )
            else
              AppButton(
                label: primaryLabel,
                onTap: onPrimary,
                size: ButtonSize.sm46,
              ),
          ],
        ),
      ),
    );
  }
}
