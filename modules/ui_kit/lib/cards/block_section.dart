import 'package:flutter/material.dart';
import 'package:ui_kit/theme/alg_icons.dart';
import 'package:ui_kit/theme/alg_shapes.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Тон шапки раздела блока (SPEC AG-0044 §2).
enum BlockSectionTone {
  /// Обычный: иконка блока на тинте primary, подпись приглушённая.
  normal,

  /// «Срок подачи прошёл»: подпись `error`, граница раздела — `borderOf(error)`.
  error,

  /// «Все шаги выполнены»: вместо иконки блока — `check` на тинте success.
  success,
}

/// Раздел спецблока в плане S8 (AG-0044, SPEC §2): шапка блока и его шаги
/// под ней.
///
/// Подложка `containerLow`, граница `outlineVariant`, радиус карточки + 6.
/// Шапка не ниже 52 и нажимается на всю ширину: иконка 32 на тинте,
/// название `rowStrong` (⏳ Q24 — `cardTitle` дизайнера), подпись `caption`,
/// справа `expand_less` / `expand_more`. Название и подпись переносятся,
/// без многоточия. Раскрытый — [children] под шапкой через `gridGap`;
/// свёрнутый — только шапка.
///
/// Скринридер: кнопка с состоянием «развёрнуто / свёрнуто» и меткой
/// «{название}, {подпись}».
class BlockSection extends StatelessWidget {
  const BlockSection({
    required this.icon,
    required this.title,
    required this.caption,
    required this.isExpanded,
    required this.onToggle,
    this.tone = BlockSectionTone.normal,
    this.children = const <Widget>[],
    super.key,
  });

  static const double headerMinHeight = 52;

  static const EdgeInsets _expandedPadding = EdgeInsets.fromLTRB(10, 6, 10, 10);
  static const EdgeInsets _collapsedPadding = EdgeInsets.symmetric(
    horizontal: 10,
    vertical: 6,
  );
  static const EdgeInsets _headerPadding = EdgeInsets.symmetric(horizontal: 4);
  static const double _radius = AlgShapes.radiusCard + 6;
  static const double _iconBox = 32;
  static const double _iconRadius = 10;
  static const double _gap = 10;
  static const double _captionGap = 2;

  /// Иконка блока — по `block_id`, выбирает экран; при [BlockSectionTone.success]
  /// не рисуется.
  final IconData icon;

  /// Название блока из банка.
  final String title;

  /// Подпись: «3 шага · подать до 20 ноября», «Все шаги выполнены»…
  final String caption;

  final bool isExpanded;
  final VoidCallback? onToggle;
  final BlockSectionTone tone;

  /// Шаги раздела и подсказки о подаче — готовые виджеты, сверху вниз.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final isError = tone == BlockSectionTone.error;
    final isDone = tone == BlockSectionTone.success;
    final accent = isDone ? colors.success : colors.primary;

    final header = Semantics(
      button: true,
      expanded: isExpanded,
      label: '$title, $caption',
      onTap: onToggle,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onToggle,
        behavior: HitTestBehavior.opaque,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: headerMinHeight),
          child: Padding(
            padding: _headerPadding,
            child: Row(
              children: <Widget>[
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.tintOf(accent),
                    borderRadius: BorderRadius.circular(_iconRadius),
                  ),
                  child: SizedBox.square(
                    dimension: _iconBox,
                    child: Icon(
                      isDone ? AlgIcons.check : icon,
                      size: AlgShapes.iconXs,
                      color: isDone ? colors.success : colors.accentText,
                    ),
                  ),
                ),
                const SizedBox(width: _gap),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        title,
                        style: AlgTypography.rowStrong.copyWith(
                          color: colors.onSurface,
                        ),
                      ),
                      const SizedBox(height: _captionGap),
                      Text(
                        caption,
                        style: AlgTypography.caption.copyWith(
                          color: isError ? colors.error : colors.onSurfaceMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: _gap),
                Icon(
                  isExpanded ? AlgIcons.expandLess : AlgIcons.expandMore,
                  size: AlgShapes.iconSm,
                  color: colors.onSurfaceMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.containerLow,
        borderRadius: BorderRadius.circular(_radius),
        border: Border.all(
          color: isError
              ? colors.borderOf(colors.error)
              : colors.outlineVariant,
        ),
      ),
      child: Padding(
        padding: isExpanded && children.isNotEmpty
            ? _expandedPadding
            : _collapsedPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            header,
            if (isExpanded)
              for (final child in children) ...<Widget>[
                const SizedBox(height: AlgShapes.gridGap),
                child,
              ],
          ],
        ),
      ),
    );
  }
}
