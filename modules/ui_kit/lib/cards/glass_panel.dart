import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:ui_kit/theme/alg_shapes.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';

/// Стеклянная подложка L1: полупрозрачная поверхность, размытие фона
/// и волосяная граница. На ней собраны все карточки кита.
///
/// Размытие живёт в одном месте намеренно: это самая дорогая часть кита,
/// и если на бюджетных Android оно окажется тяжёлым, выключается [isBlurred]
/// здесь, а не в каждой карточке.
class GlassPanel extends StatelessWidget {
  const GlassPanel({
    required this.child,
    this.padding = EdgeInsets.zero,
    this.radius = AlgShapes.radiusCard,
    this.isBlurred = true,
    this.borderColor,
    super.key,
  });

  final Widget child;
  final EdgeInsets padding;
  final double radius;
  final bool isBlurred;

  /// Граница вместо `outlineVariant` — `borderError` у карточки, которая
  /// требует внимания (`SubmissionCard` «Срок вышел»). Тинта нет.
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final borderRadius = BorderRadius.circular(radius);

    final surface = DecoratedBox(
      decoration: BoxDecoration(
        color: colors.glass,
        borderRadius: borderRadius,
        border: Border.all(color: borderColor ?? colors.outlineVariant),
      ),
      child: Padding(padding: padding, child: child),
    );

    if (!isBlurred) return surface;

    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: AlgShapes.blur,
          sigmaY: AlgShapes.blur,
        ),
        child: surface,
      ),
    );
  }
}
