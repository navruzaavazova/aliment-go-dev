import 'package:flutter/material.dart';
import 'package:ui_kit/cards/glass_panel.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Объяснение на стекле: капс-заголовок и текст `row` `onSurfaceVariant` —
/// «Почему останавливаемся» на S8-stop (SPEC AG-0015 §5).
///
/// Заголовок — свой, а не `SectionCaps`: внутри карточки он без отступа 4,
/// как у `RequirementsCard`.
class ExplanationCard extends StatelessWidget {
  const ExplanationCard({required this.title, required this.text, super.key});

  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: 15,
    vertical: 14,
  );
  static const double _titleGap = 8;

  /// Заголовок в sentence case: капс поднимает карточка.
  final String title;

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;

    return GlassPanel(
      padding: _padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Semantics(
            header: true,
            label: title,
            excludeSemantics: true,
            child: Text(
              title.toUpperCase(),
              style: AlgTypography.caps.copyWith(color: colors.onSurfaceMuted),
            ),
          ),
          const SizedBox(height: _titleGap),
          Text(
            text,
            style: AlgTypography.row.copyWith(color: colors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
