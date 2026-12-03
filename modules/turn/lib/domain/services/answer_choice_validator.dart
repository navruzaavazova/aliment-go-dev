import 'package:alimony_core/alimony_core.dart';
import 'package:reference/reference.dart';
import 'package:turn/domain/entities/answer_choice.dart';

/// Что не так с ответом на карточке S7 (D66). Ошибки показываются после
/// «Продолжить»; тексты — у экрана.
enum QuestionAnswerError {
  /// Ответа нет — «Выберите ответ».
  notAnswered,

  /// Период не годами: не четыре цифры, позже текущего года, «с» позже «по»,
  /// «по» или «по сегодня» без «с». Пустой период — не ошибка (D67).
  periodInvalid,

  /// Обязательное поле `fields` пустое.
  requiredFieldEmpty,

  /// `multi` с «Ничего из этого»: ничего не отмечено.
  nothingSelected,

  /// Дата раскрытия не `дд.мм.гггг`, такой даты нет или раньше 1900
  /// (D74). Пустая — не ошибка: поле внутри раскрытия необязательно
  /// (контракт `FollowUpAnswer`).
  dateInvalid,

  /// Дата раскрытия позже сегодня — своя ошибка, как в анкете
  /// (решение 03.12, AG-0054).
  dateInFuture,

  /// Месяц периода не `мм.гггг` или позже текущего, «по» без «с» (D74).
  monthInvalid,

  /// «По месяц» раньше «С месяца» — «Раньше начала периода» (Д-144).
  monthBeforeStart,
}

/// Проверка выбора на карточке S7 перед отправкой — чистая, без состояния.
///
/// Текущий год и день — параметрами: «позже текущего» в тестах не должно
/// плыть вместе с календарём. Без `today` граница даты и месяца — конец
/// `currentYear`.
abstract final class AnswerChoiceValidator {
  static const int _minYear = 1900;
  static final RegExp _year = RegExp(r'^\d{4}$');
  static final RegExp _date = RegExp(r'^(\d{2})\.(\d{2})\.(\d{4})$');
  static final RegExp _month = RegExp(r'^(\d{2})\.(\d{4})$');

  /// Ошибка ответа на [question]; `null` — ответ полный.
  static QuestionAnswerError? validate(
    Question question,
    AnswerChoice? choice, {
    required int currentYear,
    DateTime? today,
  }) {
    if (choice != null && choice.isUnknown) return null;

    if (!question.isAnswerable) {
      // Единственный ответ — «Не знаю».
      return QuestionAnswerError.notAnswered;
    }

    if (question.type == QuestionType.fields) {
      return _fieldsError(question, choice);
    }

    final values = choice?.values ?? const <String>{};
    if (values.isEmpty) {
      return hasExclusive(question)
          ? QuestionAnswerError.nothingSelected
          : QuestionAnswerError.notAnswered;
    }

    final followUp = question.supportedFollowUp;
    if (followUp != null && values.contains(followUp.onValue)) {
      final day = today ?? DateTime(currentYear, 12, 31);
      final period = choice?.period;

      return switch (followUp.kind) {
        QuestionFollowUpKind.yearPeriod => _periodError(period, currentYear),
        QuestionFollowUpKind.monthPeriod => monthPeriodError(
          period,
          today: day,
        ),
        QuestionFollowUpKind.date => _dateError(choice?.date, day),
        QuestionFollowUpKind.text || QuestionFollowUpKind.unknown => null,
      };
    }

    return null;
  }

  /// Дата как введена (`дд.мм.гггг`) → день; пусто, не дата, раньше 1900
  /// или позже [today] — `null`.
  static DateTime? parseDate(String? text, {required DateTime today}) {
    final date = _calendarDate(text);

    return date == null || _isFuture(date, today) ? null : date;
  }

  /// `дд.мм.гггг` → день календаря без проверки «не позже сегодня»; не
  /// дата или раньше 1900 — `null`.
  static DateTime? _calendarDate(String? text) {
    final match = text == null ? null : _date.firstMatch(text);
    if (match == null) return null;

    final [day, month, year] = [
      for (final group in [1, 2, 3]) int.parse(match.group(group) ?? ''),
    ];
    final date = DateTime(year, month, day);
    // `DateTime` переносит 31.02 на март — такая дата не та, что ввели.
    if (date.day != day || date.month != month || year < _minYear) {
      return null;
    }

    return date;
  }

  static bool _isFuture(DateTime date, DateTime today) =>
      date.isAfter(DateTime(today.year, today.month, today.day));

  /// Период «месяц и год» как введён → `MonthPeriod` (D74): «с» без «по» —
  /// один месяц, «по сегодня» — `toMonth` `null`. Пусто или с ошибкой —
  /// `null`: что из этого ошибка, решает [monthPeriodError].
  static MonthPeriod? parseMonthPeriod(
    AnswerPeriodDraft? period, {
    required DateTime today,
  }) => period == null || monthPeriodError(period, today: today) != null
      ? null
      : switch (_parseMonth(period.from, today)) {
          final from? => MonthPeriod(
            fromMonth: from,
            toMonth: period.toToday
                ? null
                : _parseMonth(period.to, today) ?? from,
          ),
          null => null,
        };

  /// Ошибка периода «месяц и год»; пустой — не ошибка, как у годов (D67).
  static QuestionAnswerError? monthPeriodError(
    AnswerPeriodDraft? period, {
    required DateTime today,
  }) {
    if (period == null || period.isEmpty) return null;

    final from = _parseMonth(period.from, today);
    if (from == null) return QuestionAnswerError.monthInvalid;
    if (period.toToday || period.to.isEmpty) return null;

    final to = _parseMonth(period.to, today);
    if (to == null) return QuestionAnswerError.monthInvalid;

    return to.compareTo(from) < 0 ? QuestionAnswerError.monthBeforeStart : null;
  }

  /// `мм.гггг` → месяц не позже текущего; иначе `null`.
  static YearMonth? _parseMonth(String text, DateTime today) {
    final match = _month.firstMatch(text);
    if (match == null) return null;

    final month = int.parse(match.group(1) ?? '');
    final year = int.parse(match.group(2) ?? '');
    if (month < 1 || month > 12 || year < _minYear) return null;

    final value = YearMonth(year, month);

    return value.compareTo(YearMonth(today.year, today.month)) > 0
        ? null
        : value;
  }

  static QuestionAnswerError? _dateError(String? text, DateTime today) {
    if (text == null || text.isEmpty) return null;

    return switch (_calendarDate(text)) {
      null => QuestionAnswerError.dateInvalid,
      final date when _isFuture(date, today) =>
        QuestionAnswerError.dateInFuture,
      _ => null,
    };
  }

  /// Пустые обязательные поля — по `key`. Экран красит именно их.
  static Set<String> emptyRequiredFields(
    Question question,
    AnswerChoice? choice,
  ) => {
    for (final field in question.fields)
      if (field.required &&
          (choice?.fieldValues[field.key]?.trim().isEmpty ?? true))
        field.key,
  };

  /// Период как введён → `YearPeriod` (D67): «с» без «по» — один год,
  /// «с» и «по сегодня» — `toYear` `null`. Пусто или не годами — `null`:
  /// что из этого ошибка, решает [validate].
  static YearPeriod? parsePeriod(
    AnswerPeriodDraft? period, {
    required int currentYear,
  }) {
    if (period == null || !_year.hasMatch(period.from)) return null;

    final from = int.parse(period.from);
    if (from < _minYear || from > currentYear) return null;
    if (period.toToday) return YearPeriod(fromYear: from);
    if (period.to.isEmpty) return YearPeriod(fromYear: from, toYear: from);
    if (!_year.hasMatch(period.to)) return null;

    final to = int.parse(period.to);
    if (to > currentYear || from > to) return null;

    return YearPeriod(fromYear: from, toYear: to);
  }

  /// У вопроса есть исключающий вариант — «Ничего из этого».
  static bool hasExclusive(Question question) =>
      question.type == QuestionType.multi &&
      question.options.any((option) => option.exclusive);

  static QuestionAnswerError? _fieldsError(
    Question question,
    AnswerChoice? choice,
  ) {
    if (emptyRequiredFields(question, choice).isNotEmpty) {
      return QuestionAnswerError.requiredFieldEmpty;
    }

    // Обязательных нет — достаточно одного непустого поля.
    return (choice?.isAnswered ?? false)
        ? null
        : QuestionAnswerError.notAnswered;
  }

  /// Период необязателен (ответ клиента 3.5, D67): пустой — ответ полный,
  /// введённый — годами.
  static QuestionAnswerError? _periodError(
    AnswerPeriodDraft? period,
    int currentYear,
  ) {
    if (period == null || period.isEmpty) return null;

    return parsePeriod(period, currentYear: currentYear) == null
        ? QuestionAnswerError.periodInvalid
        : null;
  }
}
