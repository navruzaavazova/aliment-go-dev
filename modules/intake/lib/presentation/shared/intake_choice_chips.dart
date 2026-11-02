import 'package:flutter/material.dart';
import 'package:ui_kit/ui_kit.dart';

/// Одиночный выбор «чипами формы 48» (design.md §4): доли на S4.3,
/// «Да · Нет · Не знаю» на S4.4 и S4.6. Ничего не выбрано — ни один чип
/// не горит.
class IntakeChoiceChips<T extends Object> extends StatelessWidget {
  const IntakeChoiceChips({
    required this.options,
    required this.selected,
    required this.onSelected,
    this.onCleared,
    this.alignment = WrapAlignment.start,
    super.key,
  });

  /// Промежуток между чипами из макета.
  static const double _gap = 8;

  /// Значение и подпись чипа в порядке показа.
  final List<(T, String)> options;

  final T? selected;
  final ValueChanged<T> onSelected;

  /// Повторное нажатие на выбранный чип снимает ответ (S4.6: «ответа нет»
  /// и «Не знаю» там — разные исходы). `null` — выбранный чип нажимается
  /// как обычный, снять ответ нельзя (S4.3, S4.4).
  final VoidCallback? onCleared;

  /// Ряды чипов: по левому краю формы или по центру (шаг статуса, D73).
  final WrapAlignment alignment;

  @override
  Widget build(BuildContext context) {
    final clear = onCleared;

    // Чип не шире ряда: длинный вариант («Работает официально и получает
    // пенсию», S4.6) занимает строку целиком, а не режется на 240 кита.
    return LayoutBuilder(
      builder: (context, constraints) => Wrap(
        alignment: alignment,
        spacing: _gap,
        runSpacing: _gap,
        children: <Widget>[
          for (final (value, label) in options)
            FilterPill(
              label: label,
              variant: ChipVariant.form,
              selected: value == selected,
              maxWidth: constraints.maxWidth,
              onTap: value == selected && clear != null
                  ? clear
                  : () => onSelected(value),
            ),
        ],
      ),
    );
  }
}
