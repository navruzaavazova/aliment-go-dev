import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ui_kit/badges/alg_status_tone.dart';
import 'package:ui_kit/badges/status_pill.dart';
import 'package:ui_kit/cards/glass_panel.dart';
import 'package:ui_kit/feedback/step_progress.dart';
import 'package:ui_kit/theme/alg_icons.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Карточка дела в списке S2 (`02 Дела`, `start-2a…2d`, AG-0030 `card-*`)
/// и в шите «Требуют действия» (`start-2c`).
///
/// Слоты без домена — что показать по делу, решает фича:
/// - [eyebrow] — строка над шапкой: `history` 14 и `caps accentText`
///   («Последнее изменённое», AG-0030 `card-guest`);
/// - шапка — [title] `rowStrong` (⏳ Q24: `cardTitle` дизайнера),
///   [subtitle] `caption muted` (у [isSubtitleError] — `error`), справа
///   [status] — `StatusPill` или `WaitBadge`;
/// - [counters] — пилюли-счётчики 24 neutral под шапкой, с переносом;
///   сколько и какие — решает фича (AG-0030 SPEC §2), рисуются у обеих;
/// - полная карточка (одно дело) — [progress] `StepProgress` и мета
///   [metaStart] слева, [metaEnd] справа; компактная — без них, поля 12;
/// - [action] — кнопка под шапкой (шит «Ещё N дел»).
///
/// Стекло L1; [hasErrorBorder] — граница `borderError` («Срок вышел»
/// в шите). Нажатие вне кнопки — [onTap].
class CaseCard extends StatelessWidget {
  const CaseCard({
    required this.title,
    this.eyebrow,
    this.subtitle,
    this.status,
    this.counters = const <String>[],
    this.progress,
    this.metaStart,
    this.metaEnd,
    this.action,
    this.isCompact = false,
    this.isSubtitleError = false,
    this.hasErrorBorder = false,
    this.isMuted = false,
    this.onTap,
    this.onLongPress,
    super.key,
  });

  /// Непрозрачность завершённого дела (AG-0031, `.dim`).
  static const double mutedOpacity = 0.72;

  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: 15,
    vertical: 14,
  );
  static const EdgeInsets _compactPadding = EdgeInsets.symmetric(
    horizontal: 15,
    vertical: 12,
  );
  static const double _headerGap = 10;
  static const double _subtitleGap = 3;
  static const double _sectionGap = 10;
  static const double _actionGap = 12;
  static const double _eyebrowGap = 6;
  static const double _eyebrowIconSize = 14;
  static const double _eyebrowIconGap = 5;
  static const double _counterGap = 6;

  final String title;

  /// Строка над шапкой в sentence case — капс рисует карточка; `null` — нет.
  final String? eyebrow;

  final String? subtitle;

  /// Справа в шапке; `null` — без статуса.
  final Widget? status;

  /// Подписи счётчиков в sentence case; пусто — счётчиков нет.
  final List<String> counters;

  /// Доля 0–1; `null` — полосы нет. Компактная карточка её не рисует.
  final double? progress;

  final String? metaStart;
  final String? metaEnd;

  /// `AppButton` `md50` на всю ширину.
  final Widget? action;

  final bool isCompact;
  final bool isSubtitleError;
  final bool hasErrorBorder;
  final VoidCallback? onTap;

  /// Долгое нажатие — шит действий (AG-0031): 500 мс, лёгкая вибрация.
  final VoidCallback? onLongPress;

  /// Завершённое дело — карточка приглушена ([mutedOpacity]).
  final bool isMuted;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final caption = subtitle;
    final badge = status;
    final value = isCompact ? null : progress;
    final start = isCompact ? null : metaStart;
    final end = isCompact ? null : metaEnd;
    final button = action;
    final mark = eyebrow;

    final card = GlassPanel(
      padding: isCompact ? _compactPadding : _padding,
      borderColor: hasErrorBorder ? colors.borderOf(colors.error) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (mark != null) ...<Widget>[
            Semantics(
              label: mark,
              excludeSemantics: true,
              child: Row(
                children: <Widget>[
                  Icon(
                    AlgIcons.history,
                    size: _eyebrowIconSize,
                    color: colors.accentText,
                  ),
                  const SizedBox(width: _eyebrowIconGap),
                  Flexible(
                    child: Text(
                      mark.toUpperCase(),
                      style: AlgTypography.caps.copyWith(
                        color: colors.accentText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: _eyebrowGap),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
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
                      const SizedBox(height: _subtitleGap),
                      Text(
                        caption,
                        style: AlgTypography.caption.copyWith(
                          color: isSubtitleError
                              ? colors.error
                              : colors.onSurfaceMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (badge != null) ...<Widget>[
                const SizedBox(width: _headerGap),
                badge,
              ],
            ],
          ),
          if (counters.isNotEmpty) ...<Widget>[
            const SizedBox(height: _sectionGap),
            Wrap(
              spacing: _counterGap,
              runSpacing: _counterGap,
              children: <Widget>[
                for (final counter in counters)
                  StatusPill(label: counter, tone: AlgStatusTone.inProgress),
              ],
            ),
          ],
          if (value != null) ...<Widget>[
            const SizedBox(height: _sectionGap),
            StepProgress(value: value),
          ],
          if (start != null || end != null) ...<Widget>[
            const SizedBox(height: _sectionGap),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Text(
                    start ?? '',
                    style: AlgTypography.caption.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
                if (end != null) ...<Widget>[
                  const SizedBox(width: _headerGap),
                  Flexible(
                    child: Text(
                      end,
                      textAlign: TextAlign.end,
                      style: AlgTypography.caption.copyWith(
                        color: colors.onSurfaceMuted,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
          if (button != null) ...<Widget>[
            const SizedBox(height: _actionGap),
            button,
          ],
        ],
      ),
    );

    final shown = isMuted ? Opacity(opacity: mutedOpacity, child: card) : card;
    final tap = onTap;
    final longPress = onLongPress;
    if (tap == null && longPress == null) return shown;

    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: tap,
        onLongPress: longPress == null
            ? null
            : () {
                unawaited(HapticFeedback.lightImpact());
                longPress();
              },
        behavior: HitTestBehavior.opaque,
        child: shown,
      ),
    );
  }
}
