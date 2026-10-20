import 'package:flutter/material.dart';
import 'package:ui_kit/badges/alg_status_tone.dart';
import 'package:ui_kit/badges/status_pill.dart';
import 'package:ui_kit/theme/alg_icons.dart';
import 'package:ui_kit/theme/alg_shapes.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Свёрнутая секция фактов: название `rowStrong`, сводка `caption muted`,
/// справа `expand_more`; нажимается целиком, ≥ 56.
///
/// [FactRow.unfilled] — секцию не заполняли: слева `edit_note`, вместо
/// шеврона — пилюля [fillLabel] («Заполнить»), [summary] — зачем она нужна.
class FactRow extends StatelessWidget {
  const FactRow({
    required this.title,
    required this.onTap,
    this.summary,
    super.key,
  }) : fillLabel = null;

  const FactRow.unfilled({
    required this.title,
    required String this.fillLabel,
    required this.onTap,
    this.summary,
    super.key,
  });

  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: 14,
    vertical: 11,
  );
  static const double _minHeight = 56;
  static const double _gap = 12;
  static const double _summaryGap = 3;
  static const double _iconSize = 20;
  static const double _leadingSize = 18;

  final String title;
  final String? summary;
  final String? fillLabel;

  /// Раскрыть секцию или, у незаполненной, перейти к заполнению.
  /// `null` — строка не нажимается.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final caption = summary;
    final fill = fillLabel;

    return Semantics(
      button: onTap != null,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: _minHeight),
          child: Padding(
            padding: _padding,
            child: Row(
              children: <Widget>[
                if (fill != null) ...<Widget>[
                  Icon(
                    AlgIcons.editNote,
                    size: _leadingSize,
                    color: colors.accentText,
                  ),
                  const SizedBox(width: _gap),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        title,
                        style: AlgTypography.rowStrong.copyWith(
                          color: colors.onSurface,
                        ),
                      ),
                      if (caption != null) ...<Widget>[
                        const SizedBox(height: _summaryGap),
                        Text(
                          caption,
                          style: AlgTypography.caption.copyWith(
                            color: colors.onSurfaceMuted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: _gap),
                if (fill != null)
                  StatusPill(label: fill, tone: AlgStatusTone.needsUser)
                else
                  Icon(
                    AlgIcons.expandMore,
                    size: _iconSize,
                    color: colors.onSurfaceMuted,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Раскрытая секция фактов: подложка `neutralTintFill`, шапка с
/// `expand_less`, строки «ключ — значение»: ключ фиксированной ширины 112
/// `caption muted`, значение `rowTitle`. Только чтение — правка фактов
/// с S3 отдельной задачей.
class FactExpanded extends StatelessWidget {
  const FactExpanded({
    required this.title,
    required this.entries,
    required this.onCollapse,
    super.key,
  });

  static const EdgeInsets _padding = EdgeInsets.fromLTRB(14, 4, 14, 10);
  static const EdgeInsets _entryPadding = EdgeInsets.symmetric(vertical: 7);
  static const double _keyWidth = 112;
  static const double _gap = 12;
  static const double _keyTop = 2;
  static const double _iconSize = 20;

  final String title;

  /// Пары (ключ, значение) готовыми строками.
  final List<(String, String)> entries;

  final VoidCallback onCollapse;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;

    return ColoredBox(
      color: colors.neutralTintFill,
      child: Padding(
        padding: _padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Semantics(
              button: true,
              expanded: true,
              child: GestureDetector(
                onTap: onCollapse,
                behavior: HitTestBehavior.opaque,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: AlgShapes.minTouch,
                  ),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          title,
                          style: AlgTypography.rowStrong.copyWith(
                            color: colors.onSurface,
                          ),
                        ),
                      ),
                      Icon(
                        AlgIcons.expandLess,
                        size: _iconSize,
                        color: colors.onSurfaceMuted,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            for (final (key, value) in entries)
              Padding(
                padding: _entryPadding,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    SizedBox(
                      width: _keyWidth,
                      child: Padding(
                        padding: const EdgeInsets.only(top: _keyTop),
                        child: Text(
                          key,
                          style: AlgTypography.caption.copyWith(
                            color: colors.onSurfaceMuted,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: _gap),
                    Expanded(
                      child: Text(
                        value,
                        style: AlgTypography.rowTitle.copyWith(
                          color: colors.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
