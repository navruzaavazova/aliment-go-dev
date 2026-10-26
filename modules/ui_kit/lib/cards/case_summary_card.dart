import 'package:flutter/material.dart';
import 'package:ui_kit/cards/glass_panel.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Сводка дела наверху S3 (`02 Дела`): про кого дело и сколько должны.
///
/// Шапка — [title] `rowStrong` (должник), [subtitle] `caption muted`,
/// справа [status]. Под гранью до краёв карточки — две ячейки:
/// [metric] числом `metric` и [detail] строкой `rowTitle`, под каждой
/// подпись `caption muted`.
class CaseSummaryCard extends StatelessWidget {
  const CaseSummaryCard({
    required this.title,
    required this.metric,
    required this.detail,
    this.subtitle,
    this.status,
    super.key,
  });

  static const EdgeInsets _padding = EdgeInsets.fromLTRB(15, 14, 15, 10);
  static const double _headerGap = 10;
  static const double _subtitleGap = 3;
  static const double _cellsGap = 12;

  final String title;
  final String? subtitle;

  /// `StatusPill` 28 или `WaitBadge`.
  final Widget? status;

  /// Долг: «320 000 ₽» · «долг на 1 сентября»; нет — «—» с `isMuted`.
  final CaseSummaryValue metric;

  /// Производство: «ИП возбуждено» · «№ … · Тверской ОСП».
  final CaseSummaryValue detail;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final caption = subtitle;
    final badge = status;
    final mutedCaption = AlgTypography.caption.copyWith(
      color: colors.onSurfaceMuted,
    );

    return GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: _padding,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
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
                      if (caption != null) ...<Widget>[
                        const SizedBox(height: _subtitleGap),
                        Text(caption, style: mutedCaption),
                      ],
                    ],
                  ),
                ),
                if (badge != null) ...<Widget>[
                  const SizedBox(width: _headerGap),
                  badge,
                ],
              ],
            ),
          ),
          ColoredBox(
            color: colors.outlineVariant,
            child: const SizedBox(height: 1),
          ),
          const SizedBox(height: _cellsGap),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Expanded(
                  child: _Cell(value: metric, style: AlgTypography.metric),
                ),
                ColoredBox(
                  color: colors.outlineVariant,
                  child: const SizedBox(width: 1),
                ),
                Expanded(
                  child: _Cell(value: detail, style: AlgTypography.rowTitle),
                ),
              ],
            ),
          ),
          const SizedBox(height: _cellsGap),
        ],
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({required this.value, required this.style});

  static const EdgeInsets _padding = EdgeInsets.symmetric(horizontal: 15);
  static const double _captionGap = 2;

  final CaseSummaryValue value;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final label = value.caption;

    return Padding(
      padding: _padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            value.value,
            style: style.copyWith(
              color: value.isMuted ? colors.onSurfaceMuted : colors.onSurface,
            ),
          ),
          if (label != null) ...<Widget>[
            const SizedBox(height: _captionGap),
            Text(
              label,
              style: AlgTypography.caption.copyWith(
                color: colors.onSurfaceMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Ячейка [CaseSummaryCard]: значение готовой строкой и подпись под ним.
class CaseSummaryValue {
  const CaseSummaryValue({
    required this.value,
    this.caption,
    this.isMuted = false,
  });

  final String value;
  final String? caption;

  /// Значения нет — «—» `onSurfaceMuted`.
  final bool isMuted;
}
