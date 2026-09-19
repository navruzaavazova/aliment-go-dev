import 'package:flutter/material.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Заголовок группы капсом: «Сейчас · 2», «Потом», «Если» (SPEC §5).
///
/// Подпись — в sentence case, капс поднимает виджет; скринридер читает
/// исходную подпись. Счётчик — через точку.
class SectionCaps extends StatelessWidget {
  const SectionCaps({required this.title, this.count, super.key});

  static const EdgeInsets _padding = EdgeInsets.only(left: 4);

  final String title;

  /// Сколько элементов в группе. `null` — без счётчика.
  final int? count;

  @override
  Widget build(BuildContext context) {
    final value = count;
    final text = value == null ? title : '$title · $value';

    return Semantics(
      header: true,
      label: text,
      excludeSemantics: true,
      child: Padding(
        padding: _padding,
        child: Text(
          text.toUpperCase(),
          style: AlgTypography.caps.copyWith(color: context.alg.onSurfaceMuted),
        ),
      ),
    );
  }
}
