import 'package:flutter/material.dart';
import 'package:ui_kit/theme/alg_icons.dart';
import 'package:ui_kit/theme/alg_shapes.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Зависимый вопрос анкеты: открылся ответом на предыдущий и стоит под ним
/// подложкой — дата постановления о расчёте или «запрашивали помесячный
/// расчёт» на S4.4 (макет AG-0024).
///
/// Подложка `containerLow` с обводкой `outlineVariant`, радиус поля;
/// заголовок — вопрос со стрелкой `subdirectory_arrow_right`, под ним ответ
/// ([child]): поле или чипы. Без [title] — одно поле, подписанное само
/// («Опишите своими словами» под «Другое», макет AG-0035, П2).
class FollowUpBlock extends StatelessWidget {
  const FollowUpBlock({
    required this.child,
    this.title,
    this.borderColor,
    super.key,
  });

  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: 14,
    vertical: 12,
  );
  static const double _gap = 10;
  static const double _iconGap = 6;
  static const double _iconSize = 18;

  final String? title;
  final Widget child;

  /// Обводка вместо `outlineVariant`. На белой карточке вопроса (S4.6)
  /// подложка блока с ней сливается — там обводка `hairline`.
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final heading = title;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.containerLow,
        borderRadius: BorderRadius.circular(AlgShapes.radiusField),
        border: Border.all(color: borderColor ?? colors.outlineVariant),
      ),
      child: Padding(
        padding: _padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (heading != null) ...<Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  ExcludeSemantics(
                    child: Icon(
                      AlgIcons.subdirectoryArrowRight,
                      size: _iconSize,
                      color: colors.onSurfaceMuted,
                    ),
                  ),
                  const SizedBox(width: _iconGap),
                  Expanded(
                    child: Text(
                      heading,
                      style: AlgTypography.label.copyWith(
                        color: colors.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: _gap),
            ],
            child,
          ],
        ),
      ),
    );
  }
}
