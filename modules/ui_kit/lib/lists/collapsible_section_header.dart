import 'package:flutter/material.dart';
import 'package:ui_kit/theme/alg_icons.dart';
import 'package:ui_kit/theme/alg_shapes.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Заголовок сворачиваемого раздела списка (AG-0031, «Завершённые · N» на S2;
/// AG-0051, «Факты дела» на S3 без счётчика):
/// `caps muted` со счётчиком и `expand_more` / `expand_less` справа,
/// вся строка — тач-зона от 48.
class CollapsibleSectionHeader extends StatelessWidget {
  const CollapsibleSectionHeader({
    required this.title,
    required this.isExpanded,
    this.count,
    this.onTap,
    super.key,
  });

  static const double _gap = 8;
  static const EdgeInsets _padding = EdgeInsets.symmetric(horizontal: 4);

  final String title;
  final int? count;
  final bool isExpanded;

  /// `null` — раздел не сворачивается (Д-105: открыт всегда), стрелки нет.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final value = count;
    final text = value == null ? title : '$title · $value';
    final tap = onTap;

    return Semantics(
      header: true,
      button: tap != null,
      expanded: tap == null ? null : isExpanded,
      label: text,
      excludeSemantics: true,
      child: InkWell(
        onTap: tap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AlgShapes.minTouch),
          child: Padding(
            padding: _padding,
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    text.toUpperCase(),
                    style: AlgTypography.caps.copyWith(
                      color: colors.onSurfaceMuted,
                    ),
                  ),
                ),
                if (tap != null) ...<Widget>[
                  const SizedBox(width: _gap),
                  Icon(
                    isExpanded ? AlgIcons.expandLess : AlgIcons.expandMore,
                    size: AlgShapes.iconSm,
                    color: colors.onSurfaceMuted,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
