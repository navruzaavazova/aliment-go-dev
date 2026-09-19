import 'package:auth/presentation/disclaimer/widgets/path_step_card.dart';
import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:ui_kit/ui_kit.dart';

/// Верх S0: три карточки пути и вордмарк (SPEC §3, S0).
///
/// Карточки не переносятся (в пакете — `nowrap`): места не хватило
/// (360 × 640, крупный шрифт) — композиция ужимается целиком, а не
/// обрезается (⏳ дизайнер №11).
class DisclaimerHero extends StatelessWidget {
  const DisclaimerHero({super.key});

  static const EdgeInsets _padding = EdgeInsets.fromLTRB(
    AlgShapes.screenPadding,
    40,
    AlgShapes.screenPadding,
    0,
  );

  static const double _cardsGap = 10;
  static const double _wordmarkGap = 32;
  static const double _captionGap = 6;

  /// Сдвиги второй и третьей карточки — лесенка из пакета.
  static const double _secondIndent = 38;
  static const double _thirdIndent = 12;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;

    return Padding(
      padding: _padding,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                PathStepCard(
                  number: 1,
                  label: locale.authDisclaimerStepForm,
                  tiltDegrees: -2,
                ),
                const SizedBox(height: _cardsGap),
                Padding(
                  padding: const EdgeInsets.only(left: _secondIndent),
                  child: PathStepCard(
                    number: 2,
                    label: locale.authDisclaimerStepSituation,
                    tiltDegrees: 1.5,
                  ),
                ),
                const SizedBox(height: _cardsGap),
                Padding(
                  padding: const EdgeInsets.only(left: _thirdIndent),
                  child: PathStepCard(
                    number: 3,
                    label: locale.authDisclaimerStepPlan,
                    tiltDegrees: -1,
                    isDone: true,
                  ),
                ),
              ],
            ),
            const SizedBox(height: _wordmarkGap),
            const _Wordmark(),
            const SizedBox(height: _captionGap),
            const _WordmarkCaption(),
          ],
        ),
      ),
    );
  }
}

/// «AlimentGo». Разряд пересчитывается под системный шрифт: `letterSpacing`
/// во Flutter — пиксели, и `textScaler` их не масштабирует.
class _Wordmark extends StatelessWidget {
  const _Wordmark();

  @override
  Widget build(BuildContext context) => Text(
    context.locale.authWordmark,
    maxLines: 1,
    softWrap: false,
    style: _tracked(
      context,
      AlgTypography.splashWordmark,
      context.alg.onSurface,
    ),
  );
}

/// «ВЗЫСКАНИЕ АЛИМЕНТОВ» — капс делает экран, скринридер читает исходную
/// строку.
class _WordmarkCaption extends StatelessWidget {
  const _WordmarkCaption();

  @override
  Widget build(BuildContext context) {
    final caption = context.locale.authWordmarkCaption;

    return Semantics(
      label: caption,
      excludeSemantics: true,
      child: Text(
        caption.toUpperCase(),
        maxLines: 1,
        softWrap: false,
        style: _tracked(
          context,
          AlgTypography.splashCaption,
          context.alg.onSurfaceMuted,
        ),
      ),
    );
  }
}

TextStyle _tracked(BuildContext context, TextStyle style, Color color) {
  final size = style.fontSize ?? 0;

  return style.copyWith(
    color: color,
    letterSpacing:
        AlgTypography.splashTrackingEm *
        MediaQuery.textScalerOf(context).scale(size),
  );
}
