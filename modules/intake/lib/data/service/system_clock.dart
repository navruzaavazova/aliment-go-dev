import 'package:intake/domain/services/clock.dart';

/// Системные часы.
class SystemClock implements Clock {
  const SystemClock();

  @override
  DateTime now() => DateTime.now();
}
