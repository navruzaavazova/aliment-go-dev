import 'package:flutter/material.dart';
import 'package:ui_kit/cards/glass_panel.dart';
import 'package:ui_kit/feedback/step_progress.dart';
import 'package:ui_kit/theme/alg_icons.dart';
import 'package:ui_kit/theme/alg_shapes.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Карточка подачи «Мои подачи» (SPEC AG-0023 §3.3): документ, срок
/// ответа пристава и выход из него.
///
/// Кит домена не знает — карточка собирается из слотов, а какое состояние
/// подачи что показывает, решает фича:
/// - шапка — [title] `rowStrong`, [subtitle] `caption muted`, справа
///   [status]: `WaitBadge` (ЖДЁМ, ПРОВЕРКА) или `StatusPill` 28;
/// - [progress] — `StepProgress` срока, под ним мета: [metaStart] слева,
///   [metaEnd] справа (`error` при [isMetaEndError]); сутки выделены
///   [isMetaStartStrong] — срок короче остальных;
/// - [note] — подпись `caption muted`: «Вручения ещё не было…»;
/// - [exit] — строка-выход под гранью: стрелка `error`, текст `rowTitle`
///   и «Открыть» с тач-зоной 48;
/// - [primaryAction] — кнопка на всю ширину («Открыть жалобу»), [link] —
///   ссылка под ней по центру или, без кнопки, слева («Добавить дату
///   вручения»).
///
/// Стекло L1 без тинта; граница `borderError` — только при
/// [hasErrorBorder] («Срок вышел»). Нажатие вне действий — [onTap].
class SubmissionCard extends StatelessWidget {
  const SubmissionCard({
    required this.title,
    required this.subtitle,
    this.status,
    this.progress,
    this.metaStart,
    this.metaEnd,
    this.isMetaStartStrong = false,
    this.isMetaEndError = false,
    this.note,
    this.exit,
    this.primaryAction,
    this.link,
    this.hasErrorBorder = false,
    this.onTap,
    super.key,
  });

  static const EdgeInsets _padding = EdgeInsets.fromLTRB(14, 12, 14, 14);
  static const double _headerGap = 10;
  static const double _subtitleGap = 3;
  static const double _progressGap = 12;
  static const double _metaGap = 8;
  static const double _noteGap = 8;
  static const double _sectionGap = 12;

  final String title;
  final String subtitle;

  /// Справа в шапке: `WaitBadge` или `StatusPill` 28; `null` — без статуса.
  final Widget? status;

  /// Доля срока 0–1; `null` — полосы и меты нет.
  final double? progress;

  /// «15 из 16 рабочих дней».
  final String? metaStart;

  /// «ответ до 12 октября».
  final String? metaEnd;

  final bool isMetaStartStrong;
  final bool isMetaEndError;

  final String? note;
  final SubmissionCardExit? exit;

  /// `AppButton` `primary md50`.
  final Widget? primaryAction;

  /// `TextLink` — «Ответ пришёл — отметить», «Добавить дату вручения».
  final Widget? link;

  final bool hasErrorBorder;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final badge = status;
    final value = progress;
    final start = metaStart;
    final end = metaEnd;
    final caption = note;
    final exitRow = exit;
    final button = primaryAction;
    final action = link;
    final mutedCaption = AlgTypography.caption.copyWith(
      color: colors.onSurfaceMuted,
    );

    final card = GlassPanel(
      padding: _padding,
      borderColor: hasErrorBorder ? colors.borderOf(colors.error) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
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
                    const SizedBox(height: _subtitleGap),
                    Text(subtitle, style: mutedCaption),
                  ],
                ),
              ),
              if (badge != null) ...<Widget>[
                const SizedBox(width: _headerGap),
                badge,
              ],
            ],
          ),
          if (value != null) ...<Widget>[
            const SizedBox(height: _progressGap),
            StepProgress(value: value),
          ],
          if (start != null || end != null) ...<Widget>[
            const SizedBox(height: _metaGap),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                if (start != null)
                  Expanded(
                    child: Text(
                      start,
                      style: isMetaStartStrong
                          ? AlgTypography.rowTitle.copyWith(
                              color: colors.onSurface,
                            )
                          : AlgTypography.caption.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                    ),
                  ),
                if (end != null) ...<Widget>[
                  const SizedBox(width: _headerGap),
                  // Tight: короткая мета («срок не идёт») тоже у правого края.
                  Flexible(
                    fit: FlexFit.tight,
                    child: Text(
                      end,
                      textAlign: TextAlign.end,
                      style: isMetaEndError
                          ? mutedCaption.copyWith(color: colors.error)
                          : mutedCaption,
                    ),
                  ),
                ],
              ],
            ),
          ],
          if (caption != null) ...<Widget>[
            const SizedBox(height: _noteGap),
            Text(caption, style: mutedCaption),
          ],
          if (exitRow != null) ...<Widget>[
            const SizedBox(height: _sectionGap),
            _ExitRow(exit: exitRow),
          ],
          if (button != null) ...<Widget>[
            const SizedBox(height: _sectionGap),
            button,
          ],
          if (action != null)
            Align(
              alignment: button == null
                  ? Alignment.centerLeft
                  : Alignment.center,
              child: action,
            ),
        ],
      ),
    );

    final tap = onTap;
    if (tap == null) return card;

    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: tap,
        behavior: HitTestBehavior.opaque,
        child: card,
      ),
    );
  }
}

/// Строка-выход карточки: что делать с ответом и «Открыть». Без
/// [actionLabel] — только текст: выход ведёт кнопка карточки.
class SubmissionCardExit {
  const SubmissionCardExit({
    required this.text,
    this.actionLabel,
    this.onAction,
  });

  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;
}

class _ExitRow extends StatelessWidget {
  const _ExitRow({required this.exit});

  static const double _iconSize = 18;
  static const double _gap = 10;
  static const EdgeInsets _iconPadding = EdgeInsets.only(top: 1);

  final SubmissionCardExit exit;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final label = exit.actionLabel;

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: colors.outlineVariant)),
      ),
      child: Padding(
        padding: const EdgeInsets.only(top: SubmissionCard._sectionGap),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Padding(
              padding: _iconPadding,
              child: Icon(
                AlgIcons.arrowForward,
                size: _iconSize,
                color: colors.error,
              ),
            ),
            const SizedBox(width: _gap),
            Expanded(
              child: Text(
                exit.text,
                style: AlgTypography.rowTitle.copyWith(color: colors.onSurface),
              ),
            ),
            if (label != null) ...<Widget>[
              const SizedBox(width: _gap),
              _ExitAction(label: label, onTap: exit.onAction),
            ],
          ],
        ),
      ),
    );
  }
}

/// «Открыть» — `chip accentText`, тач-зона 48 выступает за строку, как
/// в макете (отрицательные поля), строку не раздвигает.
class _ExitAction extends StatelessWidget {
  const _ExitAction({required this.label, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;

    return Semantics(
      button: true,
      enabled: onTap != null,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AlgShapes.minTouch,
            minWidth: AlgShapes.minTouch,
          ),
          child: Align(
            alignment: Alignment.topCenter,
            widthFactor: 1,
            heightFactor: 1,
            child: Text(
              label,
              style: AlgTypography.chip.copyWith(color: colors.accentText),
            ),
          ),
        ),
      ),
    );
  }
}
