import 'dart:async';

import 'package:auth/domain/services/clock.dart';

/// Часы под управлением теста: время двигает [advance], тик шлёт [tick].
///
/// Тики не привязаны к [advance] намеренно — тест сам решает, что проверить:
/// «время прошло, тика ещё не было» и «тик пришёл» — разные состояния.
class FakeClock implements Clock {
  FakeClock([DateTime? start]) : _now = start ?? DateTime.utc(2026, 9, 20, 12);

  DateTime _now;
  final StreamController<void> _ticks = StreamController<void>.broadcast();

  /// Сколько подписок на тики живо сейчас — проверка, что таймер снят.
  int listeners = 0;

  @override
  DateTime now() => _now;

  @override
  Stream<void> ticks(Duration period) => _counted(_ticks.stream);

  Stream<void> _counted(Stream<void> source) async* {
    listeners++;
    try {
      yield* source;
    } finally {
      listeners--;
    }
  }

  void advance(Duration duration) => _now = _now.add(duration);

  void tick() => _ticks.add(null);

  /// Сдвинуть время и сразу прислать тик.
  void elapse(Duration duration) {
    advance(duration);
    tick();
  }

  Future<void> dispose() => _ticks.close();
}
