import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:ui_kit/badges/alg_status_tone.dart';
import 'package:ui_kit/badges/status_pill.dart';
import 'package:ui_kit/theme/alg_icons.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Состояние спецблока в списке «Что ещё можно сделать» (макет AG-0035, П1).
enum BlockRowState {
  /// Блока нет в плане: шеврон, тап — вопросы блока.
  notStarted,

  /// Шаги блока в плане: пилюля «В плане» и стрелка вниз, тап — к шагам.
  inPlan,

  /// Блок закрыт по ответам: название приглушено, причина одной строкой
  /// и «Пройти заново».
  closed,
}

/// Строка спецблока на S8 (AG-0037, D74): название `rowTitle`, под ним
/// подпись `caption` — пояснение блока, номера шагов или причина закрытия;
/// справа — по [state]. Нажимается вся строка, высота не меньше 60.
///
/// Строки стоят в `BlockList` — линии между ними рисует список.
class BlockRow extends StatelessWidget {
  const BlockRow({
    required this.title,
    required this.state,
    required this.onTap,
    this.subtitle,
    super.key,
  });

  static const double minHeight = 60;

  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: 14,
    vertical: 9,
  );
  static const double _gap = 12;
  static const double _subtitleGap = 3;
  static const double _iconSize = 20;

  final String title;

  /// Пояснение «не начат», «Шаги 5–6 в плане» или причина закрытия;
  /// `null` — строка из одного названия.
  final String? subtitle;

  final BlockRowState state;

  /// У закрытого — то же, что «Пройти заново».
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final locale = context.locale;
    final caption = subtitle;

    return Semantics(
      button: true,
      enabled: onTap != null,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: minHeight),
          child: Padding(
            padding: _padding,
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        title,
                        style: AlgTypography.rowTitle.copyWith(
                          color: state == BlockRowState.closed
                              ? colors.onSurfaceMuted
                              : colors.onSurface,
                        ),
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
                const SizedBox(width: _gap),
                ...switch (state) {
                  BlockRowState.notStarted => <Widget>[
                    ExcludeSemantics(
                      child: Icon(
                        AlgIcons.chevronRight,
                        size: _iconSize,
                        color: colors.onSurfaceMuted,
                      ),
                    ),
                  ],
                  BlockRowState.inPlan => <Widget>[
                    StatusPill(
                      label: locale.kitBlockInPlan,
                      tone: AlgStatusTone.needsUser,
                    ),
                    const SizedBox(width: _gap),
                    ExcludeSemantics(
                      child: Icon(
                        AlgIcons.arrowDownward,
                        size: _iconSize,
                        color: colors.onSurfaceMuted,
                      ),
                    ),
                  ],
                  BlockRowState.closed => <Widget>[
                    Text(
                      locale.kitBlockRestart,
                      style: AlgTypography.chip.copyWith(
                        color: colors.accentText,
                      ),
                    ),
                  ],
                },
              ],
            ),
          ),
        ),
      ),
    );
  }
}
