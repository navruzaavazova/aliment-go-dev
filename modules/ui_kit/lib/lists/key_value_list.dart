import 'package:flutter/material.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Паспорт документа: ключ слева приглушённым, значение справа не шире
/// 62 % строки, волосяные линии между строками с отступом 14 (SPEC §5).
///
/// Длинное значение переносится, а не обрезается: это данные документа.
class KeyValueList extends StatelessWidget {
  const KeyValueList({required this.entries, super.key});

  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: 14,
    vertical: 12,
  );
  static const double _valueShare = 0.62;
  static const double _gap = 12;
  static const double _dividerInset = 14;

  final List<KeyValueEntry> entries;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (var index = 0; index < entries.length; index++) ...<Widget>[
          if (index > 0)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: _dividerInset),
              child: ColoredBox(
                color: colors.outlineVariant,
                child: const SizedBox(height: 1, width: double.infinity),
              ),
            ),
          _Row(entry: entries[index]),
        ],
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.entry});

  final KeyValueEntry entry;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final child = entry.child;

    return Padding(
      padding: KeyValueList._padding,
      child: LayoutBuilder(
        builder: (context, constraints) => Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: Text(
                entry.label,
                style: AlgTypography.row.copyWith(color: colors.onSurfaceMuted),
              ),
            ),
            const SizedBox(width: KeyValueList._gap),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: constraints.maxWidth * KeyValueList._valueShare,
              ),
              child:
                  child ??
                  Text(
                    entry.value ?? '',
                    textAlign: TextAlign.end,
                    style: AlgTypography.rowTitle.copyWith(
                      color: colors.onSurface,
                    ),
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Пара «ключ — значение» для [KeyValueList].
///
/// Значение — строка или готовый виджет кита: срок ответа показывается
/// `WaitBadge`, а не текстом (SPEC §5).
class KeyValueEntry {
  const KeyValueEntry.text(this.label, String this.value) : child = null;

  const KeyValueEntry.widget(this.label, Widget this.child) : value = null;

  final String label;
  final String? value;
  final Widget? child;
}
