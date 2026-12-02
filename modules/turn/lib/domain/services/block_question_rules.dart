import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:reference/reference.dart';
import 'package:turn/domain/entities/answer_choice.dart';
import 'package:turn/domain/entities/answered_fact.dart';

/// Правила вопросов спецблока на S7 (architecture §7.4 «Когда вопрос блока
/// отвечен», D74) — чистые, без состояния.
///
/// 1. Вопрос отвечен в `facts`, только если значение его поля — из его
///    вариантов ([isAnsweredInFacts]).
/// 2. `show_if` — по ответу этого хода; целевой отброшен как отвеченный —
///    по `facts`; целевой скрыт — зависимый тоже ([visibleQuestions]).
///    Целевой — вопрос «по кнопке» (`on_demand`), которого нет ни в ходе,
///    ни в `facts`, — условие не проверяется, если не скрыт сам целевой:
///    его цепочка `show_if` — по тем же правилам (D89, ревью AG-0054).
/// 3. Шаг-отметка (D89) — вопросы `ask` и зависимые от них по `show_if`
///    ([askSet]).
abstract final class BlockQuestionRules {
  /// Значения ответа в поле `facts`: строка — она сама, массив — его
  /// элементы, объект — `status` (`FollowUpAnswer`, `liability.administrative`)
  /// или `values` (`MultiFollowUpAnswer`). Поля нет, `null` или другая
  /// форма — `null`: не отвечено.
  static Set<String>? factValues(Question question, RawFacts facts) =>
      switch (facts.at(question.field)) {
        FactPresent(:final value) => _valuesOf(value),
        FactAbsent() => null,
      };

  /// Правило 1: значения поля — из `options[].value` вопроса; `[]` —
  /// ответ, только если у вопроса есть исключающий вариант.
  static bool isAnsweredInFacts(Question question, RawFacts facts) {
    final values = factValues(question, facts);
    if (values == null) return false;
    if (values.isEmpty) {
      return question.options.any((option) => option.exclusive);
    }

    final options = {for (final option in question.options) option.value};

    return options.containsAll(values);
  }

  /// Правило 1 по списку: какие из [questions] отвечены в [facts] —
  /// по `question_id`, со значениями поля.
  static Map<String, AnsweredFact> answeredInFacts(
    Iterable<Question> questions,
    RawFacts facts,
  ) => Map.unmodifiable({
    for (final question in questions)
      if (isAnsweredInFacts(question, facts))
        if (factValues(question, facts) case final values?)
          question.id: AnsweredFact(question: question, values: values),
  });

  /// Правило 2: какие из [questions] видны при выборе [choices].
  ///
  /// [answeredInFacts] — отброшенные как отвеченные вопросы блока: условие
  /// по их значению, если целевой вопрос не задаётся. Отброшенный целевой
  /// сам виден, только если видна его цепочка `show_if` — иначе скрыт
  /// и зависимый (устаревшее значение в `facts` не открывает вопрос).
  /// Целевого нет ни среди вопросов, ни среди отброшенных — зависимый
  /// скрыт: условие проверить не по чему. Исключение — целевой из
  /// [onDemand] (вопросы «по кнопке» блока по id): его задаёт только кнопка
  /// шага, и пока он не отвечен, условие не проверяется — зависимый виден,
  /// если виден сам целевой по своей цепочке `show_if`. `q12_3` при входе
  /// в «Арест» до опросника — виден; после «Арест — Нет» — скрыт: целевой
  /// `q12_9` скрыт за `q12_7` (D89, ревью AG-0054).
  static List<Question> visibleQuestions(
    List<Question> questions,
    Map<String, AnswerChoice> choices, {
    Map<String, AnsweredFact> answeredInFacts = const {},
    Map<String, Question> onDemand = const {},
  }) {
    final byId = {for (final question in questions) question.id: question};
    final visible = <String, bool>{};

    bool isVisible(Question question, Set<String> path) {
      if (visible[question.id] case final known?) return known;

      final showIf = question.showIf;
      final targetId = showIf?.questionId;
      // Цикл условий — битый банк: вопрос скрыт, а не зависание.
      final inCycle = targetId != null && path.contains(targetId);
      final next = {...path, question.id};
      final bool result;
      if (showIf == null) {
        result = true;
      } else if (inCycle) {
        result = false;
      } else if (byId[targetId] case final target?) {
        final choice = choices[target.id];
        result =
            isVisible(target, next) &&
            choice != null &&
            !choice.isUnknown &&
            choice.values.any(showIf.values.contains);
      } else if (answeredInFacts[targetId] case final fact?) {
        result =
            isVisible(fact.question, next) &&
            fact.values.any(showIf.values.contains);
      } else if (onDemand[targetId] case final target?) {
        result = isVisible(target, next);
      } else {
        result = false;
      }

      return visible[question.id] = result;
    }

    return [
      for (final question in questions)
        if (isVisible(question, const {})) question,
    ];
  }

  /// Вопросы шага-отметки (D89): [ask] и вопросы, которые от них зависят
  /// по `show_if`, — на любой глубине, в порядке [blockQuestions] (порядок
  /// банка — порядок на S7). Вопросов [ask] среди [blockQuestions] нет —
  /// пусто.
  static List<Question> askSet(
    List<Question> blockQuestions,
    Iterable<String> ask,
  ) {
    final ids = {
      for (final question in blockQuestions)
        if (ask.contains(question.id)) question.id,
    };
    if (ids.isEmpty) return const [];

    var grown = true;
    while (grown) {
      final dependents = {
        for (final question in blockQuestions)
          if (ids.contains(question.showIf?.questionId)) question.id,
      };
      grown = !ids.containsAll(dependents);
      ids.addAll(dependents);
    }

    return List.unmodifiable([
      for (final question in blockQuestions)
        if (ids.contains(question.id)) question,
    ]);
  }

  /// «Пройти заново»: прежний ответ из `facts` → выбор на карточке.
  /// Ответ, который карточка не покажет (не из вариантов, другой формы),
  /// — `null`: вопрос без ответа, данные в деле целы (план AG-0037, риски).
  static AnswerChoice? choiceFromFacts(Question question, RawFacts facts) {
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

  static Set<String>? _valuesOf(Object? value) => switch (value) {
    final String value => {value},
    {'status': final String status} => {status},
    _ => _strings(value is Map<String, Object?> ? value['values'] : value),
  };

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
