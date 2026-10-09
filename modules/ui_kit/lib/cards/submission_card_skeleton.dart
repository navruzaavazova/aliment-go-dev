import 'dart:async';

import 'package:flutter/material.dart';
import 'package:ui_kit/cards/glass_panel.dart';
import 'package:ui_kit/feedback/skeleton_shimmer_line.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';

/// Скелет `SubmissionCard` — загрузка «Мои подачи» (SPEC AG-0023 §2.1):
/// геометрия карточки — название, подзаголовок, полоса срока и мета.
///
/// [animate] выключает шиммер в тестах, как у `PlanSkeleton`.
class SubmissionCardSkeleton extends StatefulWidget {
  const SubmissionCardSkeleton({this.animate = true, super.key});

  static const EdgeInsets _padding = EdgeInsets.fromLTRB(14, 12, 14, 14);

  final bool animate;

  @override
  State<SubmissionCardSkeleton> createState() => _SubmissionCardSkeletonState();
}

class _SubmissionCardSkeletonState extends State<SubmissionCardSkeleton>
    with SingleTickerProviderStateMixin {
  static const Duration _period = Duration(milliseconds: 1400);

  /// Полосы сверху вниз: отступ, доля ширины, высота — название,
  /// подзаголовок, полоса срока, мета.
  static const List<(double, double, double)> _lines = [
    (0, 0.72, 14),
    (8, 0.48, 10),
    (14, 1, 4),
    (8, 0.4, 10),
  ];

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _period,
  );

  @override
  void initState() {
    super.initState();
    if (widget.animate) unawaited(_controller.repeat());
  }

  @override
  void didUpdateWidget(SubmissionCardSkeleton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animate == oldWidget.animate) return;

    if (widget.animate) {
      unawaited(_controller.repeat());
    } else {
      _controller
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;

    // Скелет декоративен: озвучивать пустые полосы нечем.
    return ExcludeSemantics(
      child: GlassPanel(
        padding: SubmissionCardSkeleton._padding,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              for (final (gap, widthFactor, height) in _lines) ...<Widget>[
                SizedBox(height: gap),
                SkeletonShimmerLine(
                  widthFactor: widthFactor,
                  height: height,
                  progress: _controller.value,
                  colors: colors,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
