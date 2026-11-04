import 'package:case_data/case_data.dart';
import 'package:history/domain/entities/clarification_line.dart';
import 'package:reference/reference.dart';

/// Уточнение журнала → строка раскрытого хода: текст вопроса и подписи
/// вариантов — из банка (вопросы клиента 🔒), ответ — по форме.
///
/// Вопроса нет в банке этой версии — `null`: строку не показываем, текст
/// вопроса не сочиняем.
abstract final class ClarificationResolver {
  static const String _unknown = 'unknown';

  static ClarificationLine? resolve(
    Clarification clarification,
    QuestionBank bank,
  ) {
    final question = bank[clarification.questionId];
    if (question == null) return null;

    return ClarificationLine(
      question: question.text,
      answer: clarification.isAssumed
          ? const ClarificationUnknown()
          : _answer(clarification.answer, question),
    );
  }

  static ClarificationAnswer _answer(AnswerValue? answer, Question question) =>
      switch (answer) {
        null => const ClarificationUnavailable(),
        // У `fields` значение с ПДн не отдаётся; у остальных `null` —
        // «Не знаю» у вопроса без варианта `unknown`.
        NullAnswerValue() when question.type == QuestionType.fields =>
          const ClarificationWithheld(),
        NullAnswerValue() => const ClarificationUnknown(),
        FieldsAnswerValue() => const ClarificationWithheld(),
        StringAnswerValue(:final value) when value == _unknown =>
          const ClarificationUnknown(),
        StringAnswerValue(:final value) => ClarificationLabels([
          _label(question, value),
        ]),
        StringListAnswerValue(:final values) when values.isEmpty => _exclusive(
          question,
        ),
        StringListAnswerValue(:final values) => _labels(question, values),
        FollowUpAnswerValue(:final status) when status == _unknown =>
          const ClarificationUnknown(),
        FollowUpAnswerValue(:final status, :final period) =>
          ClarificationFollowUp(
            label: _label(question, status),
            period: period,
          ),
        // Раскрытия спецблоков (D74): в журнале — только подпись варианта,
        // дата, месяцы и текст не показываются (AG-0037, S10 вне задачи).
        MonthFollowUpAnswerValue(:final status) ||
        DateFollowUpAnswerValue(:final status) ||
        TextFollowUpAnswerValue(
          :final status,
        ) when status == _unknown => const ClarificationUnknown(),
        MonthFollowUpAnswerValue(:final status) ||
        DateFollowUpAnswerValue(:final status) ||
        TextFollowUpAnswerValue(
          :final status,
        ) => ClarificationLabels([_label(question, status)]),
        MultiFollowUpAnswerValue(:final values) => _labels(question, values),
      };

  static ClarificationLabels _labels(Question question, List<String> values) =>
      ClarificationLabels(
        List.unmodifiable(values.map((value) => _label(question, value))),
      );

  /// Подпись варианта; ответ `text` и `region` — как есть.
  static String _label(Question question, String value) {
    for (final option in question.options) {
      if (option.value == value) return option.label;
    }

    return value;
  }

  /// Пустой `multi` — «Ничего из этого»: подпись исключающего варианта.
  static ClarificationAnswer _exclusive(Question question) {
    for (final option in question.options) {
      if (option.exclusive) return ClarificationLabels([option.label]);
    }

    return const ClarificationUnavailable();
  }
}
