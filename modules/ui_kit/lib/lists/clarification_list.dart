import 'package:flutter/material.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Уточнения раскрытого хода S10: заголовок капсом «Уточнения · N», пары
/// «вопрос → ответ» и строка о допущении (SPEC AG-0033 §2). Только чтение.
///
/// Вопрос — колонка 96 `caption` `onSurfaceMuted`, ответ — `row` `onSurface`;
/// оба переносятся. Подписи приходят готовыми из словаря фичи.
class ClarificationList extends StatelessWidget {
  const ClarificationList({
    required this.title,
    required this.entries,
    this.note,
    super.key,
  });

  static const double _questionWidth = 96;
  static const double _gap = 12;
  static const double _rowPadding = 6;
  static const double _titleGap = 2;
  static const double _questionTop = 2;
  static const double _noteTop = 10;

  /// «Уточнения · 3» — капс поднимает виджет.
  final String title;

  final List<ClarificationEntry> entries;

  /// «„Не знаю“ стало допущением в версии 2.»; `null` — строки нет.
  final String? note;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final footnote = note;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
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
        for (final entry in entries)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: _rowPadding),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                SizedBox(
                  width: _questionWidth,
                  child: Padding(
                    padding: const EdgeInsets.only(top: _questionTop),
                    child: Text(
                      entry.question,
                      style: AlgTypography.caption.copyWith(
                        color: colors.onSurfaceMuted,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: _gap),
                Expanded(
                  child: Text(
                    entry.answer,
                    style: AlgTypography.row.copyWith(color: colors.onSurface),
                  ),
                ),
              ],
            ),
          ),
        if (footnote != null)
          Padding(
            padding: const EdgeInsets.only(top: _noteTop),
            child: Text(
              footnote,
              style: AlgTypography.caption.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
  }
}

/// Пара «вопрос — ответ» для [ClarificationList].
class ClarificationEntry {
  const ClarificationEntry({required this.question, required this.answer});

  final String question;
  final String answer;
}
