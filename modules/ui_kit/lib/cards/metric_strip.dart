import 'package:flutter/material.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Полоса из 2–3 чисел с подписями, разделённых волосяными линиями (SPEC §5):
/// сводка дела, итог плана.
class MetricStrip extends StatelessWidget {
  const MetricStrip({required this.items, super.key});

  static const EdgeInsets _cellPadding = EdgeInsets.symmetric(
    horizontal: 8,
    vertical: 12,
  );
  static const double _labelGap = 2;

  final List<MetricItem> items;

  @override
  Widget build(BuildContext context) {
    // Проверки — здесь, а не в конструкторе: полоса собирается `const`,
    // а длина списка в константном `assert` недоступна.
    assert(
      items.length >= 2 && items.length <= 3,
      'MetricStrip — 2–3 метрики (SPEC §5)',
    );
    // Цветом — не больше одного числа: акцент, повторённый дважды, перестаёт
    // быть акцентом.
    assert(
      items.where((item) => item.isAccent).length <= 1,
      'В MetricStrip цветом выделяется не больше одного числа (SPEC §5)',
    );
    final colors = context.alg;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (var index = 0; index < items.length; index++) ...<Widget>[
            if (index > 0)
              ColoredBox(
                color: colors.outlineVariant,
                child: const SizedBox(width: 1),
              ),
            Expanded(
              child: Padding(
                padding: _cellPadding,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    // Число не переносится: «320 / 000 ₽» на двух строках
                    // читается как два числа. Не влезает — ужимается.
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        items[index].value,
                        maxLines: 1,
                        style: AlgTypography.metric.copyWith(
                          color: items[index].isAccent
                              ? colors.accentText
                              : items[index].isMuted
                              ? colors.onSurfaceMuted
                              : colors.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(height: _labelGap),
                    Text(
                      items[index].label,
                      textAlign: TextAlign.center,
                      style: AlgTypography.caption.copyWith(
                        color: colors.onSurfaceMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Одна метрика [MetricStrip]: число готовой строкой и подпись.
class MetricItem {
  const MetricItem({
    required this.value,
    required this.label,
    this.isAccent = false,
    this.isMuted = false,
  });

  /// Готовая строка: «320 000 ₽», «5 из 13». Вместо нуля вызывающий
  /// передаёт «—» (SPEC §5): кит числа не форматирует.
  final String value;
  final String label;

  /// Число цветом акцента. Не больше одного на полосу.
  final bool isAccent;

  /// Числа нет — «—» `onSurfaceMuted` (SPEC AG-0015 §4).
  final bool isMuted;
}
