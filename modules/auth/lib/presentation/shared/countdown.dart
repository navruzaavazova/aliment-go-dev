/// Остаток до [deadline] на момент [now], округлённый вверх до секунды.
///
/// Вверх — чтобы таймер не показывал «00:00» за долю секунды до срока
/// и не давал нажать раньше, чем сервер примет.
Duration remainingUntil(DateTime deadline, DateTime now) {
  final left = deadline.difference(now);
  if (left <= Duration.zero) return Duration.zero;

  final wholeSeconds = left.inSeconds;
  final hasFraction = left.inMilliseconds % Duration.millisecondsPerSecond != 0;

  return Duration(seconds: hasFraction ? wholeSeconds + 1 : wholeSeconds);
}

/// Срок в целых минутах, вверх: 900 с → 15, 61 с → 2, 1 с → 1.
int wholeMinutesUp(Duration duration) =>
    (duration.inSeconds + Duration.secondsPerMinute - 1) ~/
    Duration.secondsPerMinute;
