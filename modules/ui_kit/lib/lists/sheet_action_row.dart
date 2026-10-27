import 'package:flutter/material.dart';
import 'package:ui_kit/theme/alg_shapes.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Строка шита действий (AG-0031, кадры `s2-menu`, `s3-menu-analyzing`):
/// иконка 20 и подпись `rowTitle`, высота от 52.
///
/// - [isDestructive] — иконка и подпись `error` («Удалить дело»);
/// - неактивная — иконка `onSurfaceMuted` и подпись на 50 %, под подписью
///   [hint] `caption`: почему нельзя («Дождитесь, пока соберём план»).
class SheetActionRow extends StatelessWidget {
  const SheetActionRow({
    required this.icon,
    required this.label,
    this.onTap,
    this.hint,
    this.isDestructive = false,
    super.key,
  });

  static const double minHeight = 52;
  static const double _disabledOpacity = 0.5;
  static const double _gap = 12;
  static const double _hintGap = 2;
  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: 14,
    vertical: 8,
  );

  final IconData icon;
  final String label;

  /// `null` — строка неактивна.
  final VoidCallback? onTap;

  /// Подпись под неактивной строкой.
  final String? hint;

  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final isEnabled = onTap != null;
    final hint = this.hint;
    final color = isDestructive ? colors.error : colors.onSurface;
    final iconColor = switch ((isEnabled, isDestructive)) {
      (false, _) => colors.onSurfaceMuted,
      (true, true) => colors.error,
      (true, false) => colors.accentText,
    };

    return Semantics(
      button: true,
      enabled: isEnabled,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: minHeight),
          child: Padding(
            padding: _padding,
            child: Row(
              children: <Widget>[
                Opacity(
                  opacity: isEnabled ? 1 : _disabledOpacity,
                  child: Icon(icon, size: AlgShapes.iconSm, color: iconColor),
                ),
                const SizedBox(width: _gap),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Opacity(
                        opacity: isEnabled ? 1 : _disabledOpacity,
                        child: Text(
                          label,
                          style: AlgTypography.rowTitle.copyWith(color: color),
                        ),
                      ),
                      if (hint != null) ...<Widget>[
                        const SizedBox(height: _hintGap),
                        Text(
                          hint,
                          style: AlgTypography.caption.copyWith(
                            color: colors.onSurfaceMuted,
                          ),
                        ),
                      ],
                    ],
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
