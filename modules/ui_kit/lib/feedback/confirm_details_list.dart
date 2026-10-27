import 'package:flutter/material.dart';
import 'package:ui_kit/theme/alg_shapes.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Плашка `containerHigh` со строками «иконка + текст» в `ConfirmDialog`
/// (AG-0031, кадр `delete`): что пропадёт вместе с делом.
class ConfirmDetailsList extends StatelessWidget {
  const ConfirmDetailsList({required this.rows, super.key});

  static const double _radius = 12;
  static const double _gap = 8;
  static const double _iconGap = 10;
  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: 14,
    vertical: 12,
  );

  /// Иконка и текст строки в порядке показа.
  final List<(IconData, String)> rows;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final style = AlgTypography.row.copyWith(color: colors.onSurfaceVariant);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.containerHigh,
        borderRadius: BorderRadius.circular(_radius),
      ),
      child: Padding(
        padding: _padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (final (index, (icon, text)) in rows.indexed) ...<Widget>[
              if (index > 0) const SizedBox(height: _gap),
              Row(
                children: <Widget>[
                  Icon(
                    icon,
                    size: AlgShapes.iconXs,
                    color: colors.onSurfaceVariant,
                  ),
                  const SizedBox(width: _iconGap),
                  Expanded(child: Text(text, style: style)),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
