import 'package:flutter/material.dart';
import 'package:ui_kit/theme/alg_icons.dart';
import 'package:ui_kit/theme/alg_shapes.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// «Обратиться к юристу» (SPEC AG-0047 §5) — пилюля во всю ширину плашки
/// юриста `StepNote` tone `lawyer`: светлая на жёлтом тинте, `support_agent`
/// и подпись. Вне плашки юриста не используется; тап открывает шит
/// с контактами юриста — его показывает экран.
class LawyerButton extends StatelessWidget {
  const LawyerButton({required this.label, required this.onTap, super.key});

  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: 14,
    vertical: 10,
  );
  static const double _iconSize = 18;
  static const double _gap = 8;

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;

    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colors.containerLow,
            borderRadius: BorderRadius.circular(AlgShapes.radiusPill),
            border: Border.all(color: colors.borderOf(colors.tertiary)),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AlgShapes.minTouch,
              minWidth: double.infinity,
            ),
            child: Padding(
              padding: _padding,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Icon(
                    AlgIcons.supportAgent,
                    size: _iconSize,
                    color: colors.onSurface,
                  ),
                  const SizedBox(width: _gap),
                  Flexible(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: AlgTypography.chip.copyWith(
                        color: colors.onSurface,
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
