import 'package:flutter/material.dart';

/// Плавающая кнопка дебага: перетаскивается по экрану, tap — открыть меню,
/// long-press — скрыть до перезапуска.
///
/// Позиция живёт в состоянии виджета: между запусками её не сохраняем —
/// после рестарта кнопка снова на своём месте, это ожидаемо.
class DebugButton extends StatefulWidget {
  const DebugButton({
    required this.onTap,
    required this.onLongPress,
    super.key,
  });

  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  State<DebugButton> createState() => _DebugButtonState();
}

class _DebugButtonState extends State<DebugButton> {
  static const double _size = 44;
  static const double _margin = 8;

  /// `null` — кнопку ещё не двигали, показываем на дефолтном месте.
  Offset? _position;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final maxLeft = (constraints.maxWidth - _size - _margin).clamp(
        _margin,
        double.infinity,
      );
      final maxTop = (constraints.maxHeight - _size - _margin).clamp(
        _margin,
        double.infinity,
      );
      final position = _clamp(
        _position ?? Offset(maxLeft, maxTop * 0.65),
        maxLeft,
        maxTop,
      );

      return Stack(
        alignment: Alignment.topLeft,
        children: [
          Positioned(
            left: position.dx,
            top: position.dy,
            child: GestureDetector(
              onTap: widget.onTap,
              onLongPress: widget.onLongPress,
              onPanUpdate: (details) => setState(
                () => _position = _clamp(
                  position + details.delta,
                  maxLeft,
                  maxTop,
                ),
              ),
              child: Container(
                width: _size,
                height: _size,
                decoration: BoxDecoration(
                  color: const Color(0xE61E2126),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: const Color(0xFF7CC4FA),
                    width: 1.5,
                  ),
                ),
                child: const Icon(
                  Icons.bug_report,
                  color: Color(0xFF7CC4FA),
                  size: 22,
                  textDirection: TextDirection.ltr,
                ),
              ),
            ),
          ),
        ],
      );
    },
  );

  /// Кнопку нельзя утащить за край экрана — вернуть её будет нечем.
  static Offset _clamp(Offset position, double maxLeft, double maxTop) =>
      Offset(
        position.dx.clamp(_margin, maxLeft),
        position.dy.clamp(_margin, maxTop),
      );
}
