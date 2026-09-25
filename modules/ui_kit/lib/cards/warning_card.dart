import 'package:flutter/material.dart';
import 'package:ui_kit/cards/glass_panel.dart';
import 'package:ui_kit/theme/alg_icons.dart';
import 'package:ui_kit/theme/alg_shapes.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Предупреждения на стекле: у каждой строки иконка `gavel` `accentText`,
/// текст `rowTitle` (S8, SPEC AG-0015 §3). Строки — в одной карточке.
class WarningCard extends StatelessWidget {
  const WarningCard({required this.items, super.key});

  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: 15,
    vertical: 13,
  );
  static const double _iconGap = 10;
  static const double _iconTop = 1;
  static const double _itemGap = 12;

  final List<String> items;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;

    return GlassPanel(
      padding: _padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (var index = 0; index < items.length; index++) ...<Widget>[
            if (index > 0) const SizedBox(height: _itemGap),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.only(top: _iconTop),
                  child: Icon(
                    AlgIcons.gavel,
                    size: AlgShapes.iconXs,
                    color: colors.accentText,
                  ),
                ),
                const SizedBox(width: _iconGap),
                Expanded(
                  child: Text(
                    items[index],
                    style: AlgTypography.rowTitle.copyWith(
                      color: colors.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
