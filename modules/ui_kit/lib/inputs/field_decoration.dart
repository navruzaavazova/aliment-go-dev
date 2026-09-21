import 'package:flutter/painting.dart';
import 'package:ui_kit/inputs/app_text_field.dart';
import 'package:ui_kit/theme/alg_colors.dart';
import 'package:ui_kit/theme/alg_shapes.dart';

/// Коробка поля ввода по состоянию — общая для [AppTextField] и
/// `AppTextArea`: фокус, ошибка и выключенное поле выглядят одинаково
/// у однострочного и многострочного поля.
///
/// В фокусе граница становится двойной `primary` и появляется мягкое
/// свечение — так поле видно даже на белом фоне.
abstract final class FieldDecoration {
  /// Свечение поля в фокусе — то же, что у главной кнопки, но слабее.
  static const double _focusGlowBlur = 20;
  static const double _focusGlowAlpha = 0.11;

  static BoxDecoration of(AlgColors colors, FieldState state) {
    final radius = BorderRadius.circular(AlgShapes.radiusField);

    return switch (state) {
      FieldState.normal => BoxDecoration(
        color: colors.containerLow,
        borderRadius: radius,
        border: Border.all(color: colors.outline),
      ),
      FieldState.focused => BoxDecoration(
        color: colors.containerLow,
        borderRadius: radius,
        border: Border.all(color: colors.primary, width: 2),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: colors.primary.withValues(alpha: _focusGlowAlpha),
            blurRadius: _focusGlowBlur,
          ),
        ],
      ),
      FieldState.error => BoxDecoration(
        color: colors.tintOf(colors.error),
        borderRadius: radius,
        border: Border.all(color: colors.error, width: 2),
      ),
      FieldState.disabled => BoxDecoration(
        color: colors.fieldDisabled,
        borderRadius: radius,
        border: Border.all(color: colors.outlineVariant),
      ),
    };
  }
}
