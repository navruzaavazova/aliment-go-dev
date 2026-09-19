extension DateTimeExtension on DateTime {
  bool isAfterOrEqualTo(DateTime date) =>
      isAtSameMomentAs(date) || isAfter(date);

  bool isBeforeOrEqualTo(DateTime date) =>
      isAtSameMomentAs(date) || isBefore(date);

  /// Включительно с обеих сторон.
  bool isBetween(DateTime start, DateTime end) =>
      isAfterOrEqualTo(start) && isBeforeOrEqualTo(end);

  /// Один календарный день (год/месяц/день), время не учитывается.
  bool isSameDay(DateTime date) =>
      year == date.year && month == date.month && day == date.day;
}
