import 'dart:async';

import 'package:flutter/material.dart';
import 'package:ui_kit/cards/glass_panel.dart';
import 'package:ui_kit/theme/alg_colors.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';

/// Скелет будущего плана — ожидание разбора на S6 (design.md §7, правило 8:
/// скелет, а не спиннер).
///
/// Геометрия повторяет карточку плана S8: номер в круге 28, строка заголовка
/// и строка меты. Номер третьего шага приглушён — шаг ещё не подобран.
/// Список стадий разбора в скелет не входит: подписей стадий нет (⏳ Q33).
///
/// [animate] выключает шиммер в тестах: бесконечная анимация не даёт дереву
/// успокоиться и рвёт снимки.
class PlanSkeleton extends StatefulWidget {
  const PlanSkeleton({this.animate = true, super.key});

  /// Столько шагов рисует карточка плана в макете S6.
  static const int stepCount = 3;

  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: 15,
    vertical: 16,
  );

  /// Круг номера шага — как у `StepCard` на S8.
  static const double _numberSize = 28;

  /// Промежутки: номер ↔ полосы, полоса ↔ полоса, шаг ↔ шаг.
  static const double _numberGap = 12;
  static const double _lineGap = 8;
  static const double _stepGap = 18;

  static const double _titleHeight = 14;
  static const double _metaHeight = 10;

  /// Доли ширины полос — заголовок шага длиннее его меты.
  static const double _titleFactor = 0.82;
  static const double _metaFactor = 0.46;

  final bool animate;

  @override
  State<PlanSkeleton> createState() => _PlanSkeletonState();
}

class _PlanSkeletonState extends State<PlanSkeleton>
    with SingleTickerProviderStateMixin {
  static const Duration _period = Duration(milliseconds: 1400);

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _period,
  );

  @override
  void initState() {
    super.initState();
    if (widget.animate) _controller.repeat();
  }

  @override
  void didUpdateWidget(PlanSkeleton oldWidget) {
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

    // Скелет декоративен: озвучивать пустые полосы нечем, состояние
    // ожидания читает подпись под скелетом.
    return ExcludeSemantics(
      child: GlassPanel(
        padding: PlanSkeleton._padding,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => Column(
            children: <Widget>[
              for (var step = 0; step < PlanSkeleton.stepCount; step++)
                Padding(
                  padding: EdgeInsets.only(
                    top: step == 0 ? 0 : PlanSkeleton._stepGap,
                  ),
                  child: _SkeletonStep(
                    // Третий шаг ещё не подобран — его номер приглушён.
                    isDimmed: step == PlanSkeleton.stepCount - 1,
                    progress: _controller.value,
                    colors: colors,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Строка скелета: круг номера и две полосы шиммера.
class _SkeletonStep extends StatelessWidget {
  const _SkeletonStep({
    required this.isDimmed,
    required this.progress,
    required this.colors,
  });

  final bool isDimmed;
  final double progress;
  final AlgColors colors;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      DecoratedBox(
        decoration: BoxDecoration(
          color: isDimmed
              ? colors.neutralTintFill
              : colors.tintOf(colors.primary),
          shape: BoxShape.circle,
        ),
        child: const SizedBox.square(dimension: PlanSkeleton._numberSize),
      ),
      const SizedBox(width: PlanSkeleton._numberGap),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            _ShimmerLine(
              widthFactor: PlanSkeleton._titleFactor,
              height: PlanSkeleton._titleHeight,
              progress: progress,
              colors: colors,
            ),
            const SizedBox(height: PlanSkeleton._lineGap),
            _ShimmerLine(
              widthFactor: PlanSkeleton._metaFactor,
              height: PlanSkeleton._metaHeight,
              progress: progress,
              colors: colors,
            ),
          ],
        ),
      ),
    ],
  );
}

/// Полоса шиммера: база кита плюс блик, который едет слева направо.
class _ShimmerLine extends StatelessWidget {
  const _ShimmerLine({
    required this.widthFactor,
    required this.height,
    required this.progress,
    required this.colors,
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
