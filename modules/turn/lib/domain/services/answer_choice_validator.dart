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
}

/// Проверка выбора на карточке S7 перед отправкой — чистая, без состояния.
///
/// Текущий год — параметром: «позже текущего» в тестах не должно плыть
/// вместе с календарём.
abstract final class AnswerChoiceValidator {
  static const int _minYear = 1900;
  static final RegExp _year = RegExp(r'^\d{4}$');

  /// Ошибка ответа на [question]; `null` — ответ полный.
  static QuestionAnswerError? validate(
    Question question,
    AnswerChoice? choice, {
    required int currentYear,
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
      return _periodError(choice?.period, currentYear);
    }

    return null;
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
