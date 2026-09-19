import 'package:flutter/material.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';

/// Прогресс анкеты, разбора, срока ответа — полоса 4 (SPEC §4).
///
/// Только полоса: подпись «шаг N из M» кит не рисует, и придумывать её здесь
/// нечего — экран ставит свой заголовок.
class StepProgress extends StatelessWidget {
  const StepProgress({required this.value, super.key});

  static const double _height = 4;
  static const double _radius = 2;

  /// Доля пройденного: 0–1.
  final double value;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;

    return Semantics(
      value: '${(value.clamp(0, 1) * 100).round()}%',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(_radius),
        child: SizedBox(
          height: _height,
          child: ColoredBox(
            color: colors.containerHigh,
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: value.clamp(0, 1),
              child: ColoredBox(color: colors.primary),
            ),
          ),
        ),
      ),
    );
  }
}
