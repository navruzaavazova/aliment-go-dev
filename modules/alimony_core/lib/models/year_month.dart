import 'package:equatable/equatable.dart';

/// Месяц года — `ГГГГ-ММ` в контракте (`MonthPeriod.from_month`).
class YearMonth extends Equatable implements Comparable<YearMonth> {
  const YearMonth(this.year, this.month) : assert(month >= 1 && month <= 12);

  /// `2023-03` → `YearMonth(2023, 3)`; не тот формат — `null`.
  static YearMonth? tryParse(String value) {
    if (!_pattern.hasMatch(value)) {
      return null;
    }
    final [year, month] = value.split('-');

    return YearMonth(int.parse(year), int.parse(month));
  }

  static final _pattern = RegExp(r'^(\d{4})-(0[1-9]|1[0-2])$');

  final int year;
  final int month;

  /// Значение контракта `ГГГГ-ММ`.
  String toWire() =>
      '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}';

  @override
  int compareTo(YearMonth other) =>
      year != other.year ? year - other.year : month - other.month;

  @override
  List<Object?> get props => [year, month];
}
