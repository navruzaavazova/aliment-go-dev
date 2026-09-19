import 'package:flutter/material.dart';
import 'package:ui_kit/theme/alg_icons.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';

/// Чекбокс кита: 26×26, радиус 8.
///
/// Своей тач-зоны 48 у него нет намеренно: чекбокс живёт в строке
/// (`ChecklistRow`, `ListRow`), и зону даёт строка целиком — иначе в списке
/// появились бы дыры между пунктами.
class AppCheckbox extends StatelessWidget {
  const AppCheckbox({
    required this.value,
    required this.onChanged,
    this.isEnabled = true,
    this.color,
    super.key,
  });

  static const double size = 26;
  static const double _radius = 8;
  static const double _borderWidth = 2;
  static const double _iconSize = 18;

  final bool value;

  /// `null` — только показ факта, без возможности переключить.
  final ValueChanged<bool>? onChanged;

  final bool isEnabled;

  /// Цвет отметки. По умолчанию — бренд; `ChecklistRow` красит отметку
  /// зелёным, как в ките Olamiz.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final isInteractive = isEnabled && onChanged != null;

    return Semantics(
      checked: value,
      enabled: isInteractive,
      child: GestureDetector(
        onTap: isInteractive ? () => onChanged?.call(!value) : null,
        behavior: HitTestBehavior.opaque,
        child: Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: value ? (color ?? colors.primary) : null,
            borderRadius: BorderRadius.circular(_radius),
            border: value
                ? null
                : Border.all(
                    color: colors.onSurfaceDisabled,
                    width: _borderWidth,
                  ),
          ),
          child: value
              ? Icon(AlgIcons.check, size: _iconSize, color: colors.onPrimary)
              : null,
        ),
      ),
    );
  }
}
