import 'package:flutter/material.dart';
import 'package:ui_kit/cards/glass_panel.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';

/// Секции фактов дела на S3 (`02 Дела`) на одном стекле, между строками —
/// волосяные линии. Строки — `FactRow` и `FactExpanded`.
class FactList extends StatelessWidget {
  const FactList({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;

    return GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (var index = 0; index < children.length; index++) ...<Widget>[
            if (index > 0)
              ColoredBox(
                color: colors.outlineVariant,
                child: const SizedBox(height: 1),
              ),
            children[index],
          ],
        ],
      ),
    );
  }
}
