import 'package:flutter/material.dart';
import 'package:ui_kit/cards/glass_panel.dart';
import 'package:ui_kit/theme/alg_icons.dart';
import 'package:ui_kit/theme/alg_shapes.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Карточка-вход в раздел со сводкой: «Мои подачи · 2 ждут ответа ·
/// ближайший 12 октября» на S8 и S3 (SPEC AG-0023 §1).
///
/// Стекло L1, иконка 20 слева, название `rowStrong`, сводка `caption`,
/// шеврон справа; нажимается целиком, высота не меньше 48. [isError] —
/// «срок вышел»: иконка `error`, сводка и граница — в тон ошибки.
class SectionLinkCard extends StatelessWidget {
  const SectionLinkCard({
    required this.title,
    required this.onTap,
    this.subtitle,
    this.icon = AlgIcons.schedule,
    this.isError = false,
    super.key,
  });

  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: 14,
    vertical: 12,
  );
  static const double _iconSize = 20;
  static const double _gap = 12;
  static const double _subtitleGap = 2;

  final String title;
  final String? subtitle;

  /// Иконка раздела; при [isError] — `error`.
  final IconData icon;

  final bool isError;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final summary = subtitle;

    return Semantics(
      button: true,
      enabled: onTap != null,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: GlassPanel(
          borderColor: isError ? colors.borderOf(colors.error) : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AlgShapes.minTouch),
            child: Padding(
              padding: _padding,
              child: Row(
                children: <Widget>[
                  Icon(
                    isError ? AlgIcons.error : icon,
                    size: _iconSize,
                    color: isError ? colors.error : colors.accentText,
                  ),
                  const SizedBox(width: _gap),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          title,
                          style: AlgTypography.rowStrong.copyWith(
                            color: colors.onSurface,
                          ),
                        ),
                        if (summary != null) ...<Widget>[
                          const SizedBox(height: _subtitleGap),
                          Text(
                            summary,
                            style: AlgTypography.caption.copyWith(
                              color: isError
                                  ? colors.error
                                  : colors.onSurfaceMuted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: _gap),
                  Icon(
                    AlgIcons.chevronRight,
                    size: _iconSize,
                    color: colors.onSurfaceMuted,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
