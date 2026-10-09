import 'package:flutter/material.dart';
import 'package:ui_kit/theme/alg_colors.dart';

/// Полоса шиммера скелетов: база кита плюс блик, который едет слева
/// направо. [progress] 0–1 — фаза блика; её ведёт контроллер скелета, чтобы
/// все полосы одного скелета блестели вместе.
class SkeletonShimmerLine extends StatelessWidget {
  const SkeletonShimmerLine({
    required this.widthFactor,
    required this.height,
    required this.progress,
    required this.colors,
    super.key,
  });

  /// Насколько блик шире полосы — чтобы он входил и выходил за края.
  static const double _sweep = 0.6;

  final double widthFactor;
  final double height;
  final double progress;
  final AlgColors colors;

  @override
  Widget build(BuildContext context) {
    // Блик едет от «за левым краем» до «за правым»: −_sweep … 1 + _sweep.
    final center = progress * (_sweep * 2 + 1) - _sweep;

    return FractionallySizedBox(
      alignment: Alignment.centerLeft,
      widthFactor: widthFactor,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(height / 2),
          gradient: LinearGradient(
            colors: <Color>[
              colors.shimmerBase,
              colors.shimmerHi,
              colors.shimmerBase,
            ],
            stops: <double>[
              (center - _sweep).clamp(0, 1),
              center.clamp(0, 1),
              (center + _sweep).clamp(0, 1),
            ],
          ),
        ),
        child: SizedBox(height: height, width: double.infinity),
      ),
    );
  }
}
