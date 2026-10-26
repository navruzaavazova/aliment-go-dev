import 'package:flutter/material.dart';
import 'package:ui_kit/cards/glass_panel.dart';
import 'package:ui_kit/cards/metric_strip.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Резюме на стекле: текст `row` `onSurfaceVariant`, под волосяной линией —
/// [MetricStrip] до краёв карточки (S8, SPEC AG-0015 §3).
///
/// На S3 (AG-0029) та же карточка несёт «Текущий план» и «Документы»:
/// [link] — `LinkRow` под волосяной линией («Открыть план», «Все
/// документы»); у устаревшего плана текст приглушён ([isTextMuted]),
/// метрик нет; у документов нет текста.
class SummaryCard extends StatelessWidget {
  const SummaryCard({
    this.text,
    this.metrics = const <MetricItem>[],
    this.link,
    this.isTextMuted = false,
    super.key,
  });

  static const EdgeInsets _textPadding = EdgeInsets.fromLTRB(15, 14, 15, 12);

  final String? text;

  /// 2–3 метрики [MetricStrip]; пусто — полосы нет.
  final List<MetricItem> metrics;

  /// `LinkRow` — строка-переход под карточкой.
  final Widget? link;

  /// Текст `onSurfaceMuted` — план устарел (S3).
  final bool isTextMuted;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final summary = text;
    final footer = link;
    final hair = ColoredBox(
      color: colors.outlineVariant,
      child: const SizedBox(height: 1),
    );

    final sections = <Widget>[
      if (summary != null)
        Padding(
          padding: _textPadding,
          child: Text(
            summary,
            style: AlgTypography.row.copyWith(
              color: isTextMuted
                  ? colors.onSurfaceMuted
                  : colors.onSurfaceVariant,
            ),
          ),
        ),
      if (metrics.isNotEmpty) MetricStrip(items: metrics),
      ?footer,
    ];

    return GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (var index = 0; index < sections.length; index++) ...<Widget>[
            if (index > 0) hair,
            sections[index],
          ],
        ],
      ),
    );
  }
}
