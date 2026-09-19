import 'package:flutter/material.dart';
import 'package:ui_kit/theme/alg_colors.dart';
import 'package:ui_kit/theme/alg_shapes.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';

/// Вариант круглой кнопки-иконки: по тому, на чём она лежит.
///
/// В alimentgo — только `surface` (SPEC §4): профиль на корневом экране.
enum IconButtonVariant {
  /// На фоне экрана — заливка карточки и граница.
  surface,

  /// Поверх фотографии — стекло.
  ///
  /// В alimentgo не используется (SPEC §4): галерея и снимки его не показывают, в экранах не брать.
  glass,

  /// Основное действие.
  ///
  /// В alimentgo не используется (SPEC §4): галерея и снимки его не показывают, в экранах не брать.
  primary,
}

/// Круглая кнопка-иконка: профиль на корневом экране, «назад», «закрыть».
///
/// Кружок 38 из кита, но тач-зона — [AlgShapes.minTouch]: круг центрируется
/// в 48 и остаётся 38 на вид.
class IconCircleButton extends StatelessWidget {
  const IconCircleButton({
    required this.icon,
    required this.onTap,
    this.variant = IconButtonVariant.surface,
    this.semanticLabel,
    super.key,
  });

  /// Диаметр самого кружка (кит).
  static const double size = 38;

  final IconData icon;

  /// Действие. `null` — кнопка выключена: у выключенной кнопки обработчика
  /// нет, как и у `AppButton`.
  final VoidCallback? onTap;
  final IconButtonVariant variant;

  /// Подпись для скринридера: у кнопки нет текста, без неё она безымянная.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final palette = _paletteOf(context.alg, variant);
    final borderColor = palette.border;

    return Semantics(
      button: true,
      enabled: onTap != null,
      label: semanticLabel,
      child: SizedBox.square(
        dimension: AlgShapes.minTouch,
        child: Center(
          child: Material(
            color: palette.background,
            shape: borderColor == null
                ? const CircleBorder()
                : CircleBorder(side: BorderSide(color: borderColor)),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              customBorder: const CircleBorder(),
              child: SizedBox.square(
                dimension: size,
                child: Icon(
                  icon,
                  size: AlgShapes.iconSm,
                  color: palette.foreground,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  static _IconButtonPalette _paletteOf(
    AlgColors colors,
    IconButtonVariant variant,
  ) => switch (variant) {
    IconButtonVariant.surface => (
      background: colors.containerLow,
      foreground: colors.onSurfaceVariant,
      border: colors.outline,
    ),
    IconButtonVariant.glass => (
      background: colors.glass,
      foreground: colors.onSurfaceVariant,
      border: colors.outlineVariant,
    ),
    IconButtonVariant.primary => (
      background: colors.primary,
      foreground: colors.onPrimary,
      border: null,
    ),
  };
}

typedef _IconButtonPalette = ({
  Color background,
  Color foreground,
  Color? border,
});
