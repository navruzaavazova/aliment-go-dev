import 'package:flutter/material.dart';
import 'package:ui_kit/theme/alg_shapes.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';

/// Переключатель кита по `AppSwitch` Olamiz DS: дорожка 48×29, бегунок 23.
///
/// Включён — дорожка `primary`, бегунок справа; выключен — `containerHigh`,
/// бегунок слева с тонкой обводкой. Недоступный включённый гаснет
/// в `primaryDisabled`. Своей тач-зоны 48 нет намеренно, как у `AppCheckbox`:
/// переключатель живёт в строке с подписью («По сегодня» на S4.4), и зону
/// даёт строка.
class AppSwitch extends StatelessWidget {
  const AppSwitch({
    required this.value,
    required this.onChanged,
    this.isEnabled = true,
    super.key,
  });

  static const double width = 48;
  static const double height = 29;
  static const double _thumbSize = 23;
  static const double _padding = 3;
  static const Duration motion = Duration(milliseconds: 160);

  final bool value;

  /// `null` — только показ, без переключения.
  final ValueChanged<bool>? onChanged;

  final bool isEnabled;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final isInteractive = isEnabled && onChanged != null;
    final trackColor = switch ((value, isEnabled)) {
      (true, true) => colors.primary,
      (true, false) => colors.primaryDisabled,
      (false, _) => colors.containerHigh,
    };

    return Semantics(
      toggled: value,
      enabled: isInteractive,
      child: GestureDetector(
        onTap: isInteractive ? () => onChanged?.call(!value) : null,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: motion,
          curve: Curves.easeInOut,
          width: width,
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: _padding),
          decoration: BoxDecoration(
            color: trackColor,
            borderRadius: BorderRadius.circular(AlgShapes.radiusPill),
          ),
          child: AnimatedAlign(
            duration: motion,
            curve: Curves.easeInOut,
            alignment: value ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              width: _thumbSize,
              height: _thumbSize,
              decoration: BoxDecoration(
                color: colors.containerLow,
                shape: BoxShape.circle,
                border: value ? null : Border.all(color: colors.outlineVariant),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
