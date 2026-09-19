import 'package:flutter/material.dart';
import 'package:ui_kit/cards/glass_panel.dart';
import 'package:ui_kit/lists/doc_row.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Список «что понадобится» на стекле: капс-заголовок и строки [DocRow]
/// с иконками `accentText` (design.md §5.2) — S1.4 «Понадобится под рукой»,
/// пустой список дел.
///
/// Заголовок — свой, а не `SectionCaps`: внутри карточки он без отступа 4,
/// так нарисовано в пакете.
class RequirementsCard extends StatelessWidget {
  const RequirementsCard({required this.title, required this.items, super.key});

  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: 15,
    vertical: 14,
  );

  static const double _titleGap = 8;

  /// Заголовок в sentence case: капс поднимает карточка.
  final String title;

  final List<RequirementItem> items;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;

    return GlassPanel(
      padding: _padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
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
          for (final item in items) DocRow(icon: item.icon, title: item.title),
        ],
      ),
    );
  }
}

/// Что понадобится: иконка и название.
class RequirementItem {
  const RequirementItem({required this.icon, required this.title});

  final IconData icon;
  final String title;
}
