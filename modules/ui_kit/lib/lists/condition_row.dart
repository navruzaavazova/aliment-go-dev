import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:ui_kit/cards/glass_panel.dart';
import 'package:ui_kit/theme/alg_shapes.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Свёрнутый шаг с условием — группа «ЕСЛИ» на S8 (design.md §5.2):
/// «**{условие}** → {что делаем}, N документов».
///
/// На стекле — в плане с документами; на `neutralTintFill` ([onTint]) —
/// в плане без документов, где шаги «если» лежат наготове (SPEC AG-0015 §4).
/// Не нажимается.
class ConditionRow extends StatelessWidget {
  const ConditionRow({
    required this.condition,
    required this.outcome,
    this.onTint = false,
    super.key,
  });

  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: 14,
    vertical: 12,
  );

  /// Условие — жирным: «Пришла отписка или срок истёк».
  final String condition;

  /// Что делаем, готовой строкой: «жалоба начальнику ОСП, 3 документа».
  final String outcome;

  final bool onTint;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final style = AlgTypography.row.copyWith(color: colors.onSurfaceVariant);

    final text = Text.rich(
      TextSpan(
        style: style,
        children: <InlineSpan>[
          TextSpan(
            text: condition,
            style: style.copyWith(
              color: colors.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
          TextSpan(text: context.locale.kitConditionOutcome(outcome)),
        ],
      ),
    );

    if (!onTint) return GlassPanel(padding: _padding, child: text);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.neutralTintFill,
        borderRadius: BorderRadius.circular(AlgShapes.radiusCard),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Padding(padding: _padding, child: text),
    );
  }
}
