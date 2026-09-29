import 'package:flutter/animation.dart';

/// Движение шага анкеты: тело шага уезжает, шапка и кнопка стоят (D55).
///
/// ⏳ дизайнер: тайминг и кривая — черновик. Общих `NavigationMotion` (Q24)
/// не трогает — у анкеты своё движение внутри экрана.
abstract final class IntakeMotion {
  /// Смена тела шага. Прогресс в шапке дорастает за `StepProgress.motion`.
  static const Duration step = Duration(milliseconds: 250);

  static const Curve curve = Curves.easeOutCubic;
}
