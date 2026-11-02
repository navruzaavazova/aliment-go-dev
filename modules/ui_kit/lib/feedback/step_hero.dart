import 'package:flutter/material.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Верх шага-вопроса анкеты (AG-0034, D73): иконка в тонированном круге,
/// под ней вопрос `h1` и пояснение `emptyText` — всё по центру. Шаг с одним
/// вопросом (статус производства) иначе выглядел бы пустым экраном.
///
/// Появляется мягко — масштаб [_startScale] → 1 и проявление за [motion];
/// при «уменьшить движение» сразу на месте. Иллюстраций-картинок в ките нет:
/// рисунок — иконка, как у `EmptyState`.
class StepHero extends StatelessWidget {
  const StepHero({
    required this.icon,
    required this.title,
    this.text,
    super.key,
  });

  /// Длительность появления.
  static const Duration motion = Duration(milliseconds: 400);

  static const double _circleSize = 96;
  static const double _iconSize = 44;
  static const double _iconGap = 20;
  static const double _textGap = 8;
  static const double _startScale = 0.85;
  static const EdgeInsets _padding = EdgeInsets.symmetric(horizontal: 12);

  final IconData icon;
  final String title;

  /// Пояснение под вопросом; `null` — только вопрос.
  final String? text;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final caption = text;
    final isStill = MediaQuery.disableAnimationsOf(context);

    return Padding(
      padding: _padding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: isStill ? 1 : 0, end: 1),
            duration: isStill ? Duration.zero : motion,
            curve: Curves.easeOutBack,
            builder: (context, value, child) => Opacity(
              opacity: value.clamp(0, 1),
              child: Transform.scale(
                scale: _startScale + (1 - _startScale) * value,
                child: child,
              ),
            ),
            child: ExcludeSemantics(
              child: Container(
                width: _circleSize,
                height: _circleSize,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colors.tintOf(colors.primary),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: _iconSize, color: colors.accentText),
              ),
            ),
          ),
          const SizedBox(height: _iconGap),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AlgTypography.h1.copyWith(color: colors.onSurface),
          ),
          if (caption != null) ...<Widget>[
            const SizedBox(height: _textGap),
            Text(
              caption,
              textAlign: TextAlign.center,
              style: AlgTypography.emptyText.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
