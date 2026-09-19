import 'package:flutter/material.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';

/// Радиокнопка кита: 22×22, точка 11 внутри.
///
/// Как и у чекбокса, тач-зону даёт строка выбора, а не сам кружок.
class AppRadio extends StatelessWidget {
  const AppRadio({
    required this.selected,
    required this.onTap,
    this.isEnabled = true,
    super.key,
  });

  static const double size = 22;
  static const double _borderWidth = 2;
  static const double _dotSize = 11;

  final bool selected;
  final VoidCallback? onTap;
  final bool isEnabled;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final isInteractive = isEnabled && onTap != null;

    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      enabled: isInteractive,
      child: GestureDetector(
        onTap: isInteractive ? onTap : null,
        behavior: HitTestBehavior.opaque,
        child: Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? colors.primary : colors.onSurfaceDisabled,
              width: _borderWidth,
            ),
          ),
          child: selected
              ? DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: const SizedBox.square(dimension: _dotSize),
                )
              : null,
        ),
      ),
    );
  }
}
