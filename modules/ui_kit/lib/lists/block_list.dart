import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:ui_kit/cards/glass_panel.dart';
import 'package:ui_kit/lists/block_row.dart';
import 'package:ui_kit/lists/section_caps.dart';
import 'package:ui_kit/theme/alg_icons.dart';
import 'package:ui_kit/theme/alg_shapes.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Список «Что ещё можно сделать · N» на S8 (макет AG-0035, П1): заголовок
/// капсом со счётчиком и строки [BlockRow] на одной стеклянной подложке.
///
/// Свёрнут после [collapsedCount] строк: под ними «Ещё N», раскрытие —
/// на месте, внизу «Свернуть» (Д-145). Порядок строк задаёт экран.
class BlockList extends StatefulWidget {
  const BlockList({
    required this.title,
    required this.rows,
    this.collapsedCount = defaultCollapsedCount,
    super.key,
  });

  /// Сколько строк видно в свёрнутом списке — 12 строк подряд вытесняют
  /// «Мои подачи» за три экрана (макет П1).
  static const int defaultCollapsedCount = 4;

  /// Заголовок без счётчика: счётчик — число [rows].
  final String title;

  final List<BlockRow> rows;
  final int collapsedCount;

  @override
  State<BlockList> createState() => _BlockListState();
}

class _BlockListState extends State<BlockList> {
  static const double _titleGap = 10;
  static const double _iconSize = 20;
  static const double _iconGap = 6;

  bool _isExpanded = false;

  void _toggle() => setState(() => _isExpanded = !_isExpanded);

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final locale = context.locale;
    final rows = widget.rows;
    final hidden = rows.length - widget.collapsedCount;
    final canCollapse = hidden > 0;
    final visible = canCollapse && !_isExpanded
        ? rows.take(widget.collapsedCount).toList(growable: false)
        : rows;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        SectionCaps(title: widget.title, count: rows.length),
        const SizedBox(height: _titleGap),
        GlassPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              for (final (index, row) in visible.indexed) ...<Widget>[
                if (index > 0) _Hairline(color: colors.outlineVariant),
                row,
              ],
              if (canCollapse) ...<Widget>[
                _Hairline(color: colors.outlineVariant),
                Semantics(
                  button: true,
                  expanded: _isExpanded,
                  child: GestureDetector(
                    onTap: _toggle,
                    behavior: HitTestBehavior.opaque,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: AlgShapes.minTouch,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          Text(
                            _isExpanded
                                ? locale.kitBlockListCollapse
                                : locale.kitBlockListMore(hidden),
                            style: AlgTypography.chip.copyWith(
                              color: colors.accentText,
                            ),
                          ),
                          const SizedBox(width: _iconGap),
                          ExcludeSemantics(
                            child: Icon(
                              _isExpanded
                                  ? AlgIcons.expandLess
                                  : AlgIcons.expandMore,
                              size: _iconSize,
                              color: colors.accentText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _Hairline extends StatelessWidget {
  const _Hairline({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: color,
    child: const SizedBox(height: 1, width: double.infinity),
  );
}
