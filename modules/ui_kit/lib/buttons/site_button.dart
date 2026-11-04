import 'package:flutter/material.dart';
import 'package:ui_kit/theme/alg_icons.dart';
import 'package:ui_kit/theme/alg_shapes.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// «Открыть сайт» в инструкции шага (D74, макет AG-0035, П7): пилюля
/// с `open_in_new` и названием сервиса — «Калькулятор неустойки».
///
/// Высота — [AlgShapes.minTouch]; адрес знает экран, кнопка — только
/// подпись и нажатие.
class SiteButton extends StatelessWidget {
  const SiteButton({required this.label, required this.onTap, super.key});

  static const EdgeInsets _padding = EdgeInsets.symmetric(horizontal: 14);
  static const double _iconSize = 18;
  static const double _gap = 6;

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;

    return Semantics(
      button: true,
      link: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colors.containerLow,
            borderRadius: BorderRadius.circular(AlgShapes.radiusPill),
            border: Border.all(color: colors.outline),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AlgShapes.minTouch),
            child: Padding(
              padding: _padding,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    AlgIcons.openInNew,
                    size: _iconSize,
                    color: colors.accentText,
                  ),
                  const SizedBox(width: _gap),
                  Flexible(
                    child: Text(
                      label,
                      style: AlgTypography.chip.copyWith(
                        color: colors.accentText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
