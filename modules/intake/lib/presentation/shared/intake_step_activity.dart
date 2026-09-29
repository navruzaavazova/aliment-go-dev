import 'package:flutter/widgets.dart';

/// Активно ли тело шага в оболочке анкеты: `false` — оно уезжает после
/// смены шага. Ставит оболочка, читает `IntakeStepChromeReporter`.
class IntakeStepActivity extends InheritedWidget {
  const IntakeStepActivity({
    required this.isActive,
    required super.child,
    super.key,
  });

  final bool isActive;

  /// Вне оболочки тело считается активным.
  static bool of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<IntakeStepActivity>()
          ?.isActive ??
      true;

  @override
  bool updateShouldNotify(IntakeStepActivity oldWidget) =>
      isActive != oldWidget.isActive;
}
