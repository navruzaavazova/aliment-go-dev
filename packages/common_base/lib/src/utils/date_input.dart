import 'package:equatable/equatable.dart';

/// Дата, введённая руками в поле `дд.мм.гггг` (поле даты кита, анкета).
///
/// Поле держит сырой текст, а не `DateTime`: иначе недописанное `12.0`
/// и пустое поле были бы неразличимы, и ошибка «такой даты нет» пропала бы.
/// Разбор — здесь, а не в поле: проверку по «Дальше» делает блок экрана,
/// и от кита он не зависит.
sealed class DateInput extends Equatable {
  const DateInput();

  /// Разбор строго по маске `дд.мм.гггг`: пустая и пробельная строка —
  /// [DateInputEmpty], неполная и несуществующая дата (`12.0`, `31.02.2024`,
  /// нулевой год) — [DateInputInvalid].
  factory DateInput.parse(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return const DateInputEmpty();

    final match = _pattern.firstMatch(trimmed);
    if (match == null) return const DateInputInvalid();

    final day = int.parse(match.group(1) ?? '');
    final month = int.parse(match.group(2) ?? '');
    final year = int.parse(match.group(3) ?? '');
    // Нулевого года в календаре нет; остальное проверяет сам `DateTime`:
    // несуществующую дату он переносит (31.02 → 03.03), и числа не сойдутся.
    if (year == 0) return const DateInputInvalid();

    final date = DateTime(year, month, day);
    final isReal = date.year == year && date.month == month && date.day == day;

    return isReal ? DateInputValid(date) : const DateInputInvalid();
  }

  static final RegExp _pattern = RegExp(r'^(\d{2})\.(\d{2})\.(\d{4})$');

  /// Дата для поля: `04.09.2026`. Время отбрасывается.
  ///
  /// Без `intl` и локали: маска поля от языка не зависит, а русское
  /// форматирование для показа — `AppDateFormat`.
  static String format(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year.toString().padLeft(4, '0');

    return '$day.$month.$year';
  }

  @override
  List<Object?> get props => [];
}

/// Поле пустое или из одних пробелов.
final class DateInputEmpty extends DateInput {
  const DateInputEmpty();
}

/// Дату не дописали или такой даты нет.
final class DateInputInvalid extends DateInput {
  const DateInputInvalid();
}

/// Настоящая дата — локальная полночь, без времени.
final class DateInputValid extends DateInput {
  const DateInputValid(this.value);

  final DateTime value;

  @override
  List<Object?> get props => [value];
}
