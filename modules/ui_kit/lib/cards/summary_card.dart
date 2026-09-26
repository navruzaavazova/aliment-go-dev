import 'package:flutter/material.dart';
import 'package:ui_kit/cards/glass_panel.dart';
import 'package:ui_kit/cards/metric_strip.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Резюме на стекле: текст `row` `onSurfaceVariant`, под волосяной линией —
/// [MetricStrip] до краёв карточки (S8, SPEC AG-0015 §3).
class SummaryCard extends StatelessWidget {
  const SummaryCard({required this.text, required this.metrics, super.key});

  static const EdgeInsets _textPadding = EdgeInsets.fromLTRB(15, 14, 15, 12);

  final String text;

  /// 2–3 метрики [MetricStrip].
  final List<MetricItem> metrics;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;

    return GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: _textPadding,
            child: Text(
              text,
              style: AlgTypography.row.copyWith(color: colors.onSurfaceVariant),
            ),
          ),
          ColoredBox(
            color: colors.outlineVariant,
            child: const SizedBox(height: 1),
          ),
          MetricStrip(items: metrics),
        ],
      ),
    );
  }
}
