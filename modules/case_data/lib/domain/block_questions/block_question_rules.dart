import 'package:case_data/domain/block_questions/answered_fact.dart';
import 'package:case_data/domain/entities/raw_facts.dart';
import 'package:reference/reference.dart';

/// Правила вопросов спецблока по банку и фактам дела (architecture §7.4
/// «Когда вопрос блока отвечен», D74, D89) — чистые, без состояния. Общие
/// для S7 (`turn`: какие вопросы задать) и S8 (`plan`: ответы на шаге-
/// отметке) — поэтому в доменном модуле, а не в фиче.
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

  /// Правило 2: какие из [questions] видны при выборе этого хода
  /// [selected] — `question_id` → отмеченные значения (пустое множество —
  /// ответа, открывающего зависимые, нет: «Не знаю» анкеты).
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
    Map<String, Set<String>> selected, {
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
        result =
            isVisible(target, next) &&
            (selected[target.id]?.any(showIf.values.contains) ?? false);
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
}
