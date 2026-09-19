import 'package:flutter/material.dart';
import 'package:ui_kit/theme/alg_icons.dart';
import 'package:ui_kit/theme/alg_shapes.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Срок ответа второй стороны: «Ответ до 12 октября».
///
/// **Единственное место жёлтого в ките** (SPEC §7, правило 1): `tertiary`
/// плотной заливкой. Ни прогресс, ни предупреждение, ни устаревший план
/// жёлтым не красятся — для них другие тоны и `InfoBanner info`.
///
/// Подпись приходит готовой строкой в sentence case, капс поднимает бейдж;
/// скринридер читает исходную подпись. «раб. дн.» в бейдж не пишется —
/// только в подпись под прогрессом (SPEC §2.4).
class WaitBadge extends StatelessWidget {
  const WaitBadge({required this.label, super.key});

  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: 12,
    vertical: 6,
  );
  static const double _iconSize = 14;
  static const double _iconGap = 6;

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;

    return Semantics(
      label: label,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.tertiary,
          borderRadius: BorderRadius.circular(AlgShapes.radiusBadge),
        ),
        child: Padding(
          padding: _padding,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                AlgIcons.schedule,
                size: _iconSize,
                color: colors.onTertiary,
              ),
              const SizedBox(width: _iconGap),
              Flexible(
                child: Text(
                  label.toUpperCase(),
                  style: AlgTypography.caps.copyWith(color: colors.onTertiary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
