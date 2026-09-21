import 'package:flutter/material.dart';
import 'package:ui_kit/ui_kit.dart';

/// Одиночный выбор «чипами формы 48» (design.md §4): доли на S4.3,
/// «Да · Нет · Не знаю» на S4.4. Ничего не выбрано — ни один чип не горит.
class IntakeChoiceChips<T extends Object> extends StatelessWidget {
  const IntakeChoiceChips({
    required this.options,
    required this.selected,
    required this.onSelected,
    super.key,
  });

  /// Промежуток между чипами из макета.
  static const double _gap = 8;

  /// Значение и подпись чипа в порядке показа.
  final List<(T, String)> options;

  final T? selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: _gap,
    runSpacing: _gap,
    children: <Widget>[
      for (final (value, label) in options)
        FilterPill(
          label: label,
          variant: ChipVariant.form,
          selected: value == selected,
          onTap: () => onSelected(value),
        ),
    ],
  );
}
