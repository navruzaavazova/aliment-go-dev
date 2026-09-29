import 'package:flutter/material.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';

/// Прогресс анкеты, разбора, срока ответа — полоса 4 (SPEC §4).
///
/// Только полоса: подпись «шаг N из M» кит не рисует, и придумывать её здесь
/// нечего — экран ставит свой заголовок.
///
/// Новое [value] полоса не ставит скачком, а дорастает (или убывает) до него
/// за [motion] — шаг анкеты читается как движение. Первое значение —
/// сразу, без анимации: вернувшийся на шаг N не видит, как полоса едет
/// с нуля. При «уменьшить движение» — всегда сразу.
class StepProgress extends StatelessWidget {
  const StepProgress({required this.value, super.key});

  /// Дорастание до нового значения. ⏳ дизайнер: тайминг — черновик.
  static const Duration motion = Duration(milliseconds: 250);

  static const double _height = 4;
  static const double _radius = 2;

  /// Доля пройденного: 0–1.
  final double value;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final target = value.clamp(0.0, 1.0);
    final isReduced = MediaQuery.disableAnimationsOf(context);

    return Semantics(
      value: '${(target * 100).round()}%',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(_radius),
        child: SizedBox(
          height: _height,
          child: ColoredBox(
            color: colors.containerHigh,
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(end: target),
              duration: isReduced ? Duration.zero : motion,
              curve: Curves.easeOutCubic,
              builder: (_, width, fill) => FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: width,
                child: fill,
              ),
              child: ColoredBox(color: colors.primary),
            ),
          ),
        ),
      ),
    );
  }
}
