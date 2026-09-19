import 'package:flutter/material.dart';
import 'package:ui_kit/badges/alg_status_tone.dart';
import 'package:ui_kit/theme/alg_shapes.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Размер пилюли статуса (SPEC §2.4).
enum StatusPillSize {
  /// 24 — внутри списка и строки документа.
  s24(24),

  /// 28 — заголовок экрана документа, правый край карточки дела.
  s28(28);

  const StatusPillSize(this.height);

  final double height;
}

/// Пилюля статуса: подпись капсом в цвете тона.
///
/// Подпись приходит снаружи готовой, в sentence case: формулировка живёт
/// в словаре фичи, экран её не переписывает. Капс — свойство вида, а не
/// строки: регистр поднимает пилюля, скринридер читает исходную подпись.
///
/// Высота — минимальная: при крупном системном шрифте пилюля растёт,
/// а не обрезает текст.
class StatusPill extends StatelessWidget {
  const StatusPill({
    required this.label,
    required this.tone,
    this.size = StatusPillSize.s24,
    this.icon,
    super.key,
  });

  static const EdgeInsets _padding = EdgeInsets.symmetric(horizontal: 9);
  static const double _iconSize = 13;
  static const double _iconGap = 4;

  final String label;
  final AlgStatusTone tone;
  final StatusPillSize size;

  /// Иконка перед подписью, 13: `schedule` у «Ждём ответ».
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final palette = tone.paletteOf(context.alg);
    final border = palette.border;
    final foreground = palette.foreground;
    final leading = icon;

    return Semantics(
      label: label,
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: size.height),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: palette.fill,
            borderRadius: BorderRadius.circular(AlgShapes.radiusPill),
            border: border == null ? null : Border.all(color: border),
          ),
          child: Padding(
            padding: _padding,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (leading != null) ...<Widget>[
                  Icon(leading, size: _iconSize, color: foreground),
                  const SizedBox(width: _iconGap),
                ],
                Flexible(
                  child: Text(
                    label.toUpperCase(),
                    style: AlgTypography.chipSm.copyWith(color: foreground),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
