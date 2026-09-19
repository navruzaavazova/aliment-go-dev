import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:ui_kit/ui_kit.dart';

/// Карточка пути на фоне S0: номер в круге и шаг — «Анкета», «Ситуация»,
/// «План». Последняя пройдена: круг бренда и галка (SPEC §3, S0).
///
/// Поворот — только в отрисовке, раскладку не двигает.
class PathStepCard extends StatelessWidget {
  const PathStepCard({
    required this.number,
    required this.label,
    required this.tiltDegrees,
    this.isDone = false,
    super.key,
  });

  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: 12,
    vertical: 10,
  );
  static const double _gap = 10;
  static const double _circleSize = 24;

  final int number;
  final String label;

  /// Наклон карточки: −2° / +1,5° / −1° по порядку.
  final double tiltDegrees;

  final bool isDone;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;

    return Transform.rotate(
      angle: tiltDegrees * math.pi / 180,
      child: GlassPanel(
        radius: AlgShapes.radiusField,
        padding: _padding,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: _circleSize,
              height: _circleSize,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isDone ? colors.primary : colors.tintOf(colors.primary),
                shape: BoxShape.circle,
              ),
              child: Text(
                '$number',
                style: AlgTypography.avatarInitialsSm.copyWith(
                  color: isDone ? colors.onPrimary : colors.accentText,
                ),
              ),
            ),
            const SizedBox(width: _gap),
            Text(
              label,
              style: AlgTypography.rowTitle.copyWith(color: colors.onSurface),
            ),
            if (isDone) ...<Widget>[
              const SizedBox(width: _gap),
              Icon(
                AlgIcons.checkCircle,
                size: AlgShapes.iconXs,
                color: colors.success,
                fill: 1,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
