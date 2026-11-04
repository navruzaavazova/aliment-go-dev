import 'package:flutter/material.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Чек-лист шага только для чтения (D74, макет AG-0035, П7): заголовок
/// капсом и пункты с точками — отмечать нечего, галочек нет. Пункты —
/// тексты клиента по `checklist_id`, не модели.
///
/// Волосяная линия сверху отделяет чек-лист от содержимого карточки.
class StepChecklist extends StatelessWidget {
  const StepChecklist({required this.title, required this.items, super.key});

  static const double _topPadding = 10;
  static const double _titleGap = 6;
  static const EdgeInsets _itemPadding = EdgeInsets.symmetric(vertical: 4);
  static const double _dotSize = 5;
  static const double _dotGap = 10;

  /// Подпись в sentence case — капс поднимает виджет.
  final String title;
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final rowStyle = AlgTypography.row.copyWith(color: colors.onSurface);

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: colors.outlineVariant)),
      ),
      child: Padding(
        padding: const EdgeInsets.only(top: _topPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Semantics(
              header: true,
              label: title,
              excludeSemantics: true,
              child: Text(
                title.toUpperCase(),
                style: AlgTypography.caps.copyWith(
                  color: colors.onSurfaceMuted,
                ),
              ),
            ),
            const SizedBox(height: _titleGap),
            for (final item in items)
              Padding(
                padding: _itemPadding,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    // Точка — по центру первой строки пункта: высоту строки
                    // задаёт невидимый символ того же стиля, так она
                    // следует за системным масштабом шрифта.
                    SizedBox(
                      width: _dotSize,
                      child: Stack(
                        alignment: Alignment.center,
                        clipBehavior: Clip.none,
                        children: <Widget>[
                          ExcludeSemantics(
                            child: Text(
                              '\u00A0',
                              style: rowStyle,
                              softWrap: false,
                            ),
                          ),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: colors.onSurfaceMuted,
                              shape: BoxShape.circle,
                            ),
                            child: const SizedBox.square(dimension: _dotSize),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: _dotGap),
                    Expanded(child: Text(item, style: rowStyle)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
