import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:reference/reference.dart';
import 'package:turn/domain/entities/answer_choice.dart';

/// Прежний ответ из `facts` → выбор на карточке S7 («Пройти заново»,
/// шаг-отметка D89). Правила, какой вопрос отвечен и виден, — общие,
/// в `case_data` (`BlockQuestionRules`); здесь — только форма черновика S7.
abstract final class BlockChoiceFromFacts {
  /// Ответ, который карточка не покажет (не из вариантов, другой формы),
  /// — `null`: вопрос без ответа, данные в деле целы (план AG-0037, риски).
  static AnswerChoice? of(Question question, RawFacts facts) {
    if (!question.isAnswerable) return null;

    final value = switch (facts.at(question.field)) {
      FactPresent(:final value) => value,
      FactAbsent() => null,
    };
    if (value == null) return null;

    final options = {for (final option in question.options) option.value};
    final followUp = question.supportedFollowUp;

    return switch (question.type) {
      QuestionType.single => switch (followUp) {
        final followUp? => _followUpChoice(followUp, value, options),
        null => _singleChoice(value, options),
      },
      QuestionType.multi => _multiChoice(question, value, options),
      _ => null,
    };
  }

  /// «Не знаю» у вопроса блока — обычный вариант `unknown` (Д-135):
  /// ссылки нет, отметка — вариантом.
  static AnswerChoice? _singleChoice(Object value, Set<String> options) =>
      value is String && options.contains(value)
      ? AnswerChoice.values({value})
      : null;

  static AnswerChoice? _followUpChoice(
    QuestionFollowUp followUp,
    Object value,
    Set<String> options,
  ) {
    if (value is! Map<String, Object?>) return null;

    final status = value['status'];
    if (status is! String || !options.contains(status)) return null;
    if (status != followUp.onValue) return AnswerChoice.values({status});

    return switch (followUp.kind) {
      QuestionFollowUpKind.date => AnswerChoice.values(
        {status},
        date: switch (value['date']) {
          final String date => _dateText(DateTime.tryParse(date)),
          _ => null,
        },
      ),
      QuestionFollowUpKind.monthPeriod => _withPeriod(
        status,
        _monthPeriod(value['period']),
      ),
      QuestionFollowUpKind.yearPeriod => _withPeriod(
        status,
        _yearPeriod(value['period']),
      ),
      QuestionFollowUpKind.text => switch (value['text']) {
        final String text => AnswerChoice.withText({status}, text),
        _ => AnswerChoice.values({status}),
      },
      QuestionFollowUpKind.unknown => null,
    };
  }

  static AnswerChoice _withPeriod(String status, AnswerPeriodDraft? period) =>
      AnswerChoice.values({status}, period: period);

  static AnswerChoice? _multiChoice(
    Question question,
    Object value,
    Set<String> options,
  ) {
    final (Object? list, Object? text) = switch (value) {
      final List<Object?> list => (list, null),
      {'values': final Object? list, 'text': final Object? text} => (
        list,
        text,
      ),
      _ => (null, null),
    };
    final values = _strings(list);
    if (values == null || !options.containsAll(values)) return null;
    if (values.isEmpty) {
      final exclusive = question.options.where((option) => option.exclusive);

      return exclusive.isEmpty
          ? null
          : AnswerChoice.values({exclusive.first.value});
    }

    return text is String
        ? AnswerChoice.withText(values, text)
        : AnswerChoice.values(values);
  }

  /// Массив строк → множество; не массив строк — `null`.
  static Set<String>? _strings(Object? list) =>
      list is List<Object?> && list.every((v) => v is String)
      ? list.cast<String>().toSet()
      : null;

  /// `ГГГГ-ММ-ДД` → как вводят: `дд.мм.гггг`.
  static String? _dateText(DateTime? date) => date == null
      ? null
      : '${_two(date.day)}.${_two(date.month)}.${date.year}';

  static AnswerPeriodDraft? _monthPeriod(Object? period) {
    if (period is! Map<String, Object?>) return null;

    final from = _month(period['from_month']);
    if (from == null) return null;
    final to = _month(period['to_month']);

    return AnswerPeriodDraft(
      from: _monthText(from),
      to: to == null ? '' : _monthText(to),
      toToday: to == null,
    );
  }

  static YearMonth? _month(Object? value) =>
      value is String ? YearMonth.tryParse(value) : null;

  static AnswerPeriodDraft? _yearPeriod(Object? period) {
    if (period is! Map<String, Object?>) return null;

    final from = period['from_year'];
    if (from is! int) return null;
    final to = period['to_year'];

    return AnswerPeriodDraft(
      from: '$from',
      to: to is int ? '$to' : '',
      toToday: to == null,
    );
  }

  static String _monthText(YearMonth month) =>
      '${_two(month.month)}.${month.year}';

  static String _two(int value) => value.toString().padLeft(2, '0');
}
