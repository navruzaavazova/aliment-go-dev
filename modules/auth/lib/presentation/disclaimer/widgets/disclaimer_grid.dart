import 'package:flutter/widgets.dart';
import 'package:ui_kit/ui_kit.dart';

/// Фон S0: сетка 28 × 28 линиями `outlineVariant`, к 80 % высоты она
/// растворяется (SPEC §3, S0: маска .9 → .4 на 55 % → 0 на 80 %).
///
/// Маска — градиентом прямо в кисти линий, а не `ShaderMask`: слой
/// под маску на весь экран дороже, а результат тот же.
class DisclaimerGrid extends StatelessWidget {
  const DisclaimerGrid({super.key});

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _GridPainter(color: context.alg.outlineVariant),
    child: const SizedBox.expand(),
  );
}

class _GridPainter extends CustomPainter {
  const _GridPainter({required this.color});

  static const double _cell = 28;
  static const double _stroke = 1;

  /// Непрозрачность маски сверху вниз и где она меняется.
  static const List<double> _maskAlphas = <double>[0.9, 0.4, 0];
  static const List<double> _maskStops = <double>[0, 0.55, 0.8];

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..strokeWidth = _stroke
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[
          for (final alpha in _maskAlphas)
            color.withValues(alpha: color.a * alpha),
        ],
        stops: _maskStops,
      ).createShader(Offset.zero & size);

    // Полпикселя — чтобы линия толщиной 1 легла в пиксель, а не размазалась
    // на два.
    for (var x = _stroke / 2; x <= size.width; x += _cell) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (var y = _stroke / 2; y <= size.height; y += _cell) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_GridPainter oldDelegate) => oldDelegate.color != color;
}
