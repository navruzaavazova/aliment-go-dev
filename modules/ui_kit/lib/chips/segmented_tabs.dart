import 'package:flutter/material.dart';
import 'package:ui_kit/theme/alg_shapes.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Взаимоисключающий факт из 2–3 значений: «Возбуждено / Не возбуждено /
/// Окончено», «Точная / Примерная» (SPEC §4).
///
/// Сегмент — пилюля 36 на вид, тач-зона — [AlgShapes.minTouch].
class SegmentedTabs extends StatelessWidget {
  const SegmentedTabs({
    required this.items,
    required this.selectedIndex,
    required this.onChanged,
    super.key,
  }) : assert(
         items.length >= 2 && items.length <= 3,
         'SegmentedTabs — 2–3 сегмента (SPEC §4)',
       );

  static const double _gap = 8;
  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: 14,
    vertical: 8,
  );

  final List<String> items;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: _gap,
    runSpacing: _gap,
    children: <Widget>[
      for (var index = 0; index < items.length; index++)
        _Segment(
          label: items[index],
          isSelected: index == selectedIndex,
          onTap: () => onChanged(index),
        ),
    ],
  );
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;

    return Semantics(
      button: true,
      inMutuallyExclusiveGroup: true,
      selected: isSelected,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        // Зона нажатия добирается до 48 прозрачными полями, вид — пилюля.
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AlgShapes.minTouch),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: isSelected ? colors.primary : colors.containerHigh,
                borderRadius: BorderRadius.circular(AlgShapes.radiusPill),
              ),
              child: Padding(
                padding: SegmentedTabs._padding,
                child: Text(
                  label,
                  style: AlgTypography.chip.copyWith(
                    color: isSelected
                        ? colors.onPrimary
                        : colors.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
