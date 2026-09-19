import 'package:auth/domain/entities/consent.dart';

/// Согласие с дисклеймером S0 на устройстве.
abstract interface class ConsentRepository {
  /// Сохранённое согласие; `null` — его нет или оно нечитаемо.
  Future<Consent?> read();

  Future<void> accept(Consent consent);

  Future<void> clear();
}
