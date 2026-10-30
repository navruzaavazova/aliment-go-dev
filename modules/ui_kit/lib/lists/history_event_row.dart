import 'package:flutter/material.dart';
import 'package:ui_kit/badges/status_pill.dart';
import 'package:ui_kit/cards/glass_panel.dart';
import 'package:ui_kit/theme/alg_colors.dart';
import 'package:ui_kit/theme/alg_icons.dart';
import 'package:ui_kit/theme/alg_shapes.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Событие ленты S10: слева точка или иконка 18, заголовок `rowTitle`
/// и подпись `caption`, справа шеврон, раскрытие или пилюля (SPEC AG-0033 §2).
///
/// - [HistoryEventRow.dot] — «Дело создано» (точка `onSurfaceDisabled`)
///   и версия плана ([isPrimary] — точка `primary`);
/// - [HistoryEventRow.icon] — ход, подача, ответ пристава.
///
/// Точка стоит в колонке ширины иконки: текст всех строк начинается
/// на одной вертикали (в макете у точки он сдвинут на 10 — ⏳ Д-132).
/// [details] — содержимое раскрытого хода под заголовком: строка
/// подсвечивается `neutralTintFill`. С [onTap] строка нажимается целиком
/// и не ниже тач-зоны 48; заголовок и подпись переносятся.
class HistoryEventRow extends StatelessWidget {
  const HistoryEventRow.dot({
    required this.title,
    this.subtitle,
    this.isPrimary = false,
    this.trailing,
    this.onTap,
    super.key,
  }) : icon = null,
       tone = HistoryEventTone.muted,
       details = null;

  const HistoryEventRow.icon({
    required IconData this.icon,
    required this.tone,
    required this.title,
    this.subtitle,
    this.trailing,
    this.details,
    this.onTap,
    super.key,
  }) : isPrimary = false;

  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: 14,
    vertical: 12,
  );
  static const double _gap = 12;
  static const double _subtitleGap = 3;
  static const double _detailsTop = 12;

  /// Отступ содержимого раскрытия — под заголовком, а не под иконкой.
  static const double detailsInset = AlgShapes.iconXs + _gap;

  final IconData? icon;
  final HistoryEventTone tone;
  final bool isPrimary;
  final String title;
  final String? subtitle;
  final HistoryEventTrailing? trailing;
  final Widget? details;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final caption = subtitle;
    final body = details;
    final end = trailing;
    final action = onTap;

    final header = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _Leading(icon: icon, tone: tone, isPrimary: isPrimary),
        const SizedBox(width: _gap),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                title,
                style: AlgTypography.rowTitle.copyWith(color: colors.onSurface),
              ),
              if (caption != null) ...<Widget>[
                const SizedBox(height: _subtitleGap),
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
        if (end != null) ...<Widget>[
          const SizedBox(width: _gap),
          _Trailing(trailing: end),
        ],
      ],
    );

    final row = ColoredBox(
      color: body == null ? Colors.transparent : colors.neutralTintFill,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: action == null ? 0 : AlgShapes.minTouch,
        ),
        child: Padding(
          padding: _padding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              header,
              if (body != null)
                Padding(
                  padding: const EdgeInsets.only(
                    top: _detailsTop,
                    left: detailsInset,
                  ),
                  child: body,
                ),
            ],
          ),
        ),
      ),
    );

    if (action == null) return row;

    final toggle = end is HistoryEventToggle ? end : null;

    return Semantics(
      button: true,
      expanded: toggle?.isExpanded,
      child: GestureDetector(
        onTap: action,
        behavior: HitTestBehavior.opaque,
        child: row,
      ),
    );
  }
}

/// Цвет иконки события ленты S10 (SPEC AG-0033 §2): ход — `accentText`,
/// подача — `success`, отказ и отписка — `error`, остальное — `onSurfaceMuted`.
enum HistoryEventTone { accent, success, error, muted }

/// Что стоит справа в [HistoryEventRow].
sealed class HistoryEventTrailing {
  const HistoryEventTrailing();
}

/// Шеврон — строка ведёт на другой экран.
final class HistoryEventChevron extends HistoryEventTrailing {
  const HistoryEventChevron();
}

/// Раскрытие на месте: `expand_more` / `expand_less`.
final class HistoryEventToggle extends HistoryEventTrailing {
  const HistoryEventToggle({required this.isExpanded});

  final bool isExpanded;
}

/// Пилюля статуса — ТЕКУЩАЯ у версии плана.
final class HistoryEventStatus extends HistoryEventTrailing {
  const HistoryEventStatus(this.pill);

  final StatusPill pill;
}

/// События одного дня ленты S10 на стеклянной подложке, с волосяными
/// линиями между строками во всю ширину (SPEC AG-0033 §2).
class HistoryEventGroup extends StatelessWidget {
  const HistoryEventGroup({required this.rows, super.key});

  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    final divider = ColoredBox(
      color: context.alg.outlineVariant,
      child: const SizedBox(height: 1, width: double.infinity),
    );

    return GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (var index = 0; index < rows.length; index++) ...<Widget>[
            if (index > 0) divider,
            rows[index],
          ],
        ],
      ),
    );
  }
}

class _Leading extends StatelessWidget {
  const _Leading({
    required this.icon,
    required this.tone,
    required this.isPrimary,
  });

  static const double _dot = 8;
  static const double _dotTop = 6;
  static const double _iconTop = 1;

  final IconData? icon;
  final HistoryEventTone tone;
  final bool isPrimary;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final glyph = icon;
    if (glyph != null) {
      return Padding(
        padding: const EdgeInsets.only(top: _iconTop),
        child: Icon(glyph, size: AlgShapes.iconXs, color: _toneColor(colors)),
      );
    }

    return SizedBox(
      width: AlgShapes.iconXs,
      child: Padding(
        padding: const EdgeInsets.only(top: _dotTop),
        child: Center(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: isPrimary ? colors.primary : colors.onSurfaceDisabled,
              shape: BoxShape.circle,
            ),
            child: const SizedBox.square(dimension: _dot),
          ),
        ),
      ),
    );
  }

  Color _toneColor(AlgColors colors) => switch (tone) {
    HistoryEventTone.accent => colors.accentText,
    HistoryEventTone.success => colors.success,
    HistoryEventTone.error => colors.error,
    HistoryEventTone.muted => colors.onSurfaceMuted,
  };
}

class _Trailing extends StatelessWidget {
  const _Trailing({required this.trailing});

  final HistoryEventTrailing trailing;

  @override
  Widget build(BuildContext context) {
    final muted = context.alg.onSurfaceMuted;

    return switch (trailing) {
      HistoryEventChevron() => Icon(
        AlgIcons.chevronRight,
        size: AlgShapes.iconSm,
        color: muted,
      ),
      HistoryEventToggle(:final isExpanded) => Icon(
        isExpanded ? AlgIcons.expandLess : AlgIcons.expandMore,
        size: AlgShapes.iconSm,
        color: muted,
      ),
      HistoryEventStatus(:final pill) => pill,
    };
  }
}
