import 'package:auth/domain/services/clock.dart';

/// Системные часы.
class SystemClock implements Clock {
  const SystemClock();

  @override
  DateTime now() => DateTime.now();

  @override
  Stream<void> ticks(Duration period) => Stream<void>.periodic(period);
}
