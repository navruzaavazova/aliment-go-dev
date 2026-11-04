import 'package:alimony_core/alimony_core.dart';

/// Внешние переходы с S8 — «Открыть сайт» в инструкции шага (D74).
///
/// Экран просит открыть сайт по id, не зная адреса: адреса зашиты
/// в реализации, модель их не пишет. Не открылось — молча (как
/// `IntakeLinks`, `DocumentLinks`).
abstract interface class PlanLinks {
  /// Сайт [link]; [StepLink.unknown] — ничего не делает.
  Future<void> open(StepLink link);
}
