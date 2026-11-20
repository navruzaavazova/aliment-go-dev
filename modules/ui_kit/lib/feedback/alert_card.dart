import 'package:flutter/material.dart';
import 'package:ui_kit/buttons/app_button.dart';
import 'package:ui_kit/buttons/button_pair.dart';
import 'package:ui_kit/theme/alg_colors.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Тон карточки-предупреждения.
///
/// `warning` объявлен в ките, но образца нет — в код не попал.
enum AlertTone {
  /// Тупик, из которого есть выход: состояние `stop`.
  error,

  /// Предупреждение, которое не ошибка и не юрист (SPEC AG-0047 §6, §10):
  /// «Досудебный этап не пройден». Подложка `background`, граница `outline`,
  /// иконка `onSurfaceVariant`; в ДС тона нет — нарисован по токенам.
  /// Кнопки необязательны: без них — только чтение.
  neutral,
}

/// Карточка с объяснением и действиями — прямо в потоке экрана.
///
/// Не модальный диалог: решение принимают на месте. Tone `error` —
/// состояние `stop`: главная кнопка и, у дела в работе, второй выход
/// (SPEC §7, правило 5). Tone `neutral` — предупреждение в разделе блока;
/// без [primaryLabel] и [onPrimary] кнопок нет (только чтение).
///
/// Кнопки — `primary sm46` и `secondary sm46`, как в ките Olamiz. В SPEC §4
/// таких сочетаний нет (`primary lg54`, `secondary md50`): отклонение отдано
/// на сверку дизайнеру (⏳ Q24, `tokens-diff.md` AG-0005).
class AlertCard extends StatelessWidget {
  const AlertCard({
    required this.icon,
    required this.title,
    required this.text,
    this.primaryLabel,
    this.onPrimary,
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

  /// Главная кнопка; `null` вместе с [onPrimary] — карточка без кнопок.
  final String? primaryLabel;
  final VoidCallback? onPrimary;

  /// Второй выход; `null` — одна кнопка: «Изменить ответ» у завершённого
  /// дела не показывается (AG-0031).
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  final AlertTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final palette = _paletteOf(colors, tone);
    final primary = primaryLabel;
    final onPrimaryTap = onPrimary;
    final hasPrimary = primary != null && onPrimaryTap != null;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.background,
        borderRadius: BorderRadius.circular(_radius),
        border: Border.all(color: palette.border),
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
                Icon(icon, size: _iconSize, color: palette.icon),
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
            if (hasPrimary) ...<Widget>[
              const SizedBox(height: _actionsTopGap),
              if (secondaryLabel case final secondary?)
                ButtonPair(
                  start: AppButton(
                    label: primary,
                    onTap: onPrimaryTap,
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
                  label: primary,
                  onTap: onPrimaryTap,
                  size: ButtonSize.sm46,
                ),
            ],
          ],
        ),
      ),
    );
  }

  static ({Color background, Color border, Color icon}) _paletteOf(
    AlgColors colors,
    AlertTone tone,
  ) => switch (tone) {
    AlertTone.error => (
      background: colors.tintOf(colors.error),
      border: colors.borderOf(colors.error),
      icon: colors.error,
    ),
    AlertTone.neutral => (
      background: colors.background,
      border: colors.outline,
      icon: colors.onSurfaceVariant,
    ),
  };
}
