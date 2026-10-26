import 'package:flutter/material.dart';
import 'package:ui_kit/cards/glass_panel.dart';
import 'package:ui_kit/theme/alg_icons.dart';
import 'package:ui_kit/theme/alg_shapes.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Тон карточки «Сейчас» (SPEC AG-0029 §3, AG-0030 §1).
enum NowCardTone {
  /// Срок вышел, пришёл ответ-выход, `stop`: стекло, граница `borderError`,
  /// иконка слева в цвете `error` (`NowCard.icon`).
  urgent,

  /// Нужны данные, готово к подаче, план устарел: сплошной
  /// `tintOf(primary)` и `borderOf(primary)`, без иконки.
  regular,
}

/// Карточка «Сейчас» над списком дел S2: одно самое срочное действие
/// по всем делам и кнопка прямо к нему (`start-2a`, `start-2b`, `start-2d`).
///
/// Капс «СЕЙЧАС» — снаружи, `SectionCaps`: карточка его не рисует. Текст
/// и кнопка приходят готовыми — какой повод что показывает, решает фича.
/// [moreLabel] — строка «Ещё N дел требуют действия» под кнопкой, тач-зона
/// 48; без [onMore] её нет.
class NowCard extends StatelessWidget {
  const NowCard({
    required this.title,
    required this.text,
    required this.action,
    this.tone = NowCardTone.regular,
    this.icon = AlgIcons.error,
    this.moreLabel,
    this.onMore,
    super.key,
  }) : assert(
         (moreLabel == null) == (onMore == null),
         'moreLabel и onMore задаются вместе',
       );

  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: 15,
    vertical: 14,
  );
  static const double _iconSize = 20;
  static const double _iconGap = 10;
  static const double _iconTop = 2;
  static const double _textGap = 6;
  static const double _actionGap = 14;
  static const double _moreGap = 4;
  static const double _moreIconSize = 18;

  /// `h2`: «Дозаполните 3 документа и подайте комплекс».
  final String title;

  /// `row onSurfaceVariant`: дело и что именно сделать.
  final String text;

  /// `AppButton` `primary md50` на всю ширину.
  final Widget action;

  final NowCardTone tone;

  /// Иконка [NowCardTone.urgent]: `error`, `markEmailUnread`, `gavel` —
  /// какую, решает фича. У `regular` не рисуется.
  final IconData icon;

  final String? moreLabel;
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final isUrgent = tone == NowCardTone.urgent;
    final more = moreLabel;
    final onMoreTap = onMore;

    final texts = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(title, style: AlgTypography.h2.copyWith(color: colors.onSurface)),
        const SizedBox(height: _textGap),
        Text(
          text,
          style: AlgTypography.row.copyWith(color: colors.onSurfaceVariant),
        ),
      ],
    );

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (isUrgent)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.only(top: _iconTop),
                child: Icon(icon, size: _iconSize, color: colors.error),
              ),
              const SizedBox(width: _iconGap),
              Expanded(child: texts),
            ],
          )
        else
          texts,
        const SizedBox(height: _actionGap),
        action,
        if (more != null && onMoreTap != null) ...<Widget>[
          const SizedBox(height: _moreGap),
          Semantics(
            button: true,
            label: more,
            excludeSemantics: true,
            child: GestureDetector(
              onTap: onMoreTap,
              behavior: HitTestBehavior.opaque,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AlgShapes.minTouch,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        more,
                        textAlign: TextAlign.center,
                        style: AlgTypography.caption.copyWith(
                          color: colors.accentText,
                        ),
                      ),
                    ),
                    Icon(
                      AlgIcons.chevronRight,
                      size: _moreIconSize,
                      color: colors.accentText,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );

    if (isUrgent) {
      return GlassPanel(
        padding: _padding,
        borderColor: colors.borderOf(colors.error),
        child: content,
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.tintOf(colors.primary),
        borderRadius: BorderRadius.circular(AlgShapes.radiusCard),
        border: Border.all(color: colors.borderOf(colors.primary)),
      ),
      child: Padding(padding: _padding, child: content),
    );
  }
}
