import 'package:flutter/material.dart';
import 'package:ui_kit/theme/alg_shapes.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Строка документа: иконка 18 и название, высота 40 (design.md §5.2).
///
/// Минимальная форма из AG-0006 (`RequirementsCard` на S1.4): строка
/// не нажимается. Статус или действие справа — никогда оба — и тач-зону 48
/// добавит задача S8/S9, когда строка станет документом дела.
class DocRow extends StatelessWidget {
  const DocRow({
    required this.icon,
    required this.title,
    this.iconColor,
    this.trailing,
    super.key,
  });

  static const double _minHeight = 40;
  static const double _gap = 10;

  final IconData icon;
  final String title;

  /// Цвет иконки. `null` — `accentText`, как у списка «понадобится».
  final Color? iconColor;

  /// Что стоит справа от названия.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final end = trailing;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: _minHeight),
      child: Row(
        children: <Widget>[
          Icon(
            icon,
            size: AlgShapes.iconXs,
            color: iconColor ?? colors.accentText,
          ),
          const SizedBox(width: _gap),
          Expanded(
            child: Text(
              title,
              style: AlgTypography.row.copyWith(color: colors.onSurface),
            ),
          ),
          if (end != null) ...<Widget>[const SizedBox(width: _gap), end],
        ],
      ),
    );
  }
}
