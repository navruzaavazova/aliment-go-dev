import 'dart:async';

import 'package:flutter/material.dart';
import 'package:ui_kit/cards/glass_panel.dart';
import 'package:ui_kit/feedback/skeleton_shimmer_line.dart';
import 'package:ui_kit/theme/alg_colors.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';

/// Скелет `CaseCard` — загрузка S2 (`02 Дела`, «S2 · загрузка»): геометрия
/// карточки, чтобы список не прыгал при появлении данных.
///
/// Полная — шапка с пилюлей, полоса прогресса и мета; [isCompact] — шапка
/// и одна строка. [animate] выключает шиммер в тестах, как у `PlanSkeleton`.
class CaseCardSkeleton extends StatefulWidget {
  const CaseCardSkeleton({
    this.isCompact = false,
    this.animate = true,
    super.key,
  });

  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: 15,
    vertical: 14,
  );

  final bool isCompact;
  final bool animate;

  @override
  State<CaseCardSkeleton> createState() => _CaseCardSkeletonState();
}

class _CaseCardSkeletonState extends State<CaseCardSkeleton>
    with SingleTickerProviderStateMixin {
  static const Duration _period = Duration(milliseconds: 1400);
  static const double _gap = 10;
  static const double _titleGap = 7;
  static const double _pillWidth = 96;
  static const double _pillHeight = 26;
  static const double _metaWidth = 120;
  static const double _metaEndWidth = 90;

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
  void didUpdateWidget(CaseCardSkeleton oldWidget) {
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
        padding: CaseCardSkeleton._padding,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final progress = _controller.value;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          _Line(
                            widthFactor: 0.64,
                            height: 14,
                            progress: progress,
                            colors: colors,
                          ),
                          const SizedBox(height: _titleGap),
                          _Line(
                            widthFactor: 0.82,
                            height: 11,
                            progress: progress,
                            colors: colors,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: _gap),
                    _Line(
                      width: _pillWidth,
                      height: _pillHeight,
                      progress: progress,
                      colors: colors,
                    ),
                  ],
                ),
                const SizedBox(height: _gap),
                if (widget.isCompact)
                  _Line(
                    widthFactor: 0.88,
                    height: 11,
                    progress: progress,
                    colors: colors,
                  )
                else ...<Widget>[
                  _Line(height: 4, progress: progress, colors: colors),
                  const SizedBox(height: _gap),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      _Line(
                        width: _metaWidth,
                        height: 11,
                        progress: progress,
                        colors: colors,
                      ),
                      _Line(
                        width: _metaEndWidth,
                        height: 11,
                        progress: progress,
                        colors: colors,
                      ),
                    ],
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Полоса скелета: доля ширины или фиксированная ширина ([width]).
class _Line extends StatelessWidget {
  const _Line({
    required this.height,
    required this.progress,
    required this.colors,
    this.widthFactor = 1,
    this.width,
  });

  final double widthFactor;
  final double? width;
  final double height;
  final double progress;
  final AlgColors colors;

  @override
  Widget build(BuildContext context) {
    final line = SkeletonShimmerLine(
      widthFactor: widthFactor,
      height: height,
      progress: progress,
      colors: colors,
    );
    final fixed = width;

    return fixed == null ? line : SizedBox(width: fixed, child: line);
  }
}
