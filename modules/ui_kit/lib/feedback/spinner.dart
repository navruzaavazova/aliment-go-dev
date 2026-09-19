import 'package:flutter/material.dart';

/// Индикатор ожидания в цвет содержимого: дорожка — тот же цвет
/// с прозрачностью.
///
/// Единственный спиннер кита. Кнопка крутит его вместо иконки (18),
/// список стадий разбора — у текущей стадии ([stageSize], SPEC §4). Не экран
/// загрузки: ожидание разбора — скелет плана (SPEC §7, правило 8).
class Spinner extends StatelessWidget {
  const Spinner({
    required this.color,
    this.size = defaultSize,
    this.strokeWidth = defaultStroke,
    super.key,
  });

  static const double defaultSize = 18;

  /// Спиннер стадии в списке стадий разбора.
  static const double stageSize = 20;
  static const double defaultStroke = 2.5;

  /// Прозрачность дорожки индикатора — из кита (`rgba(255,255,255,.35)`
  /// на синей кнопке).
  static const double _trackAlpha = 0.35;

  final Color color;
  final double size;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CircularProgressIndicator(
      strokeWidth: strokeWidth,
      color: color,
      backgroundColor: color.withValues(alpha: _trackAlpha),
    ),
  );
}
