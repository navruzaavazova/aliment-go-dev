extension DurationExtension on Duration {
  /// `mm:ss` — таймер обратного отсчёта: `05:07`, `14:38`.
  ///
  /// Минуты не сворачиваются в часы: полтора часа это `90:00`, а не `30:00`.
  /// Отсчёт приходит с сервера (`retry_after_sec`) и может быть любым, а час
  /// молча потерянных минут выглядит как «время идёт назад».
  String printDurationMMss() => '${_twoDigits(inMinutes)}:${_secondsPart()}';

  /// `m:ss` — то же без ведущего нуля в минутах: `0:42`, `14:38`.
  String printDurationMss() => '$inMinutes:${_secondsPart()}';

  String _secondsPart() =>
      _twoDigits(inSeconds.remainder(Duration.secondsPerMinute));

  static String _twoDigits(int n) => n.toString().padLeft(2, '0');
}
