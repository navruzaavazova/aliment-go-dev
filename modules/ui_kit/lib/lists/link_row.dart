import 'package:flutter/material.dart';
import 'package:ui_kit/theme/alg_icons.dart';
import 'package:ui_kit/theme/alg_shapes.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Строка-ссылка в раздел: «Документы · 3», «Вся история» (SPEC §5).
///
/// Высота 48 — она же тач-зона, нажимается целиком. [muted] — раздел пока
/// неактуален: подпись уходит из акцента в `onSurfaceVariant`, но строка
/// остаётся рабочей.
class LinkRow extends StatelessWidget {
  const LinkRow({
    required this.title,
    required this.onTap,
    this.meta,
    this.muted = false,
    super.key,
  });

  static const EdgeInsets _padding = EdgeInsets.symmetric(horizontal: 14);
  static const double _gap = 8;

  final String title;

  /// Мета справа от подписи: «3 документа», «2 события».
  final String? meta;

  final VoidCallback? onTap;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final details = meta;

    return Semantics(
      button: true,
      enabled: onTap != null,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AlgShapes.minTouch),
          child: Padding(
            padding: _padding,
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    title,
                    style: AlgTypography.rowTitle.copyWith(
                      color: muted
                          ? colors.onSurfaceVariant
                          : colors.accentText,
                    ),
                  ),
                ),
                if (details != null) ...<Widget>[
                  const SizedBox(width: _gap),
                  Flexible(
                    child: Text(
                      details,
                      textAlign: TextAlign.end,
                      style: AlgTypography.caption.copyWith(
                        color: colors.onSurfaceMuted,
                      ),
                    ),
                  ),
                ],
                const SizedBox(width: _gap),
                Icon(
                  AlgIcons.chevronRight,
                  size: AlgShapes.iconSm,
                  color: colors.onSurfaceMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
