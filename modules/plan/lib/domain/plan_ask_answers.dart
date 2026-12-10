import 'package:case_data/case_data.dart';
import 'package:plan/domain/entities/plan_screen_data.dart';
import 'package:reference/reference.dart';

/// «Вы отметили» на шаге-отметке (AG-0054, SPEC §1): что уже отмечено
/// по вопросам `ask` — из фактов дела, по тем же правилам, что S7 отметки
/// (`BlockQuestionRules` в `case_data`).
abstract final class PlanAskAnswers {
  /// Разделитель подсказки в подписи варианта: «Да, получил(а) — укажите
  /// дату.» → «Да, получил(а)».
  static const String _promptSeparator = ' — ';

  /// Строки панели: вопросы набора отметки ([BlockQuestionRules.askSet]),
  /// видимые по `show_if` при текущих фактах и отвеченные в них, в порядке
  /// банка. Выбор «хода» — ответы из фактов, как S7 подставляет их при
  /// «Изменить отметку»; вопросы блока вне набора — по фактам; целевой
  /// `on_demand` без ответа — по исключению D89.
  static List<PlanAskAnswer> of({
    required QuestionBank bank,
    required String blockId,
    required List<String> ask,
    required RawFacts facts,
  }) {
    final blockQuestions = bank.questionsOf(blockId);
    final set = BlockQuestionRules.askSet(blockQuestions, ask);
    if (set.isEmpty) return const [];

    final inSet = {for (final question in set) question.id};
    final answered = BlockQuestionRules.answeredInFacts(set, facts);
    final visible = BlockQuestionRules.visibleQuestions(
      set,
      {
        for (final MapEntry(:key, :value) in answered.entries)
          key: value.values,
      },
      answeredInFacts: BlockQuestionRules.answeredInFacts(
        blockQuestions.where((question) => !inSet.contains(question.id)),
        facts,
      ),
      onDemand: {
        for (final question in blockQuestions)
          if (question.onDemand) question.id: question,
      },
    );

    return List.unmodifiable([
      for (final question in visible)
        if (answered[question.id] case final fact?)
          _answerOf(question, fact.values, facts),
    ]);
  }

  static PlanAskAnswer _answerOf(
    Question question,
    Set<String> values,
    RawFacts facts,
  ) {
    final followUp = question.supportedFollowUp;
    final isDateFollowUp =
        followUp != null &&
        followUp.kind == QuestionFollowUpKind.date &&
        values.contains(followUp.onValue);
    // Раскрытие `date` в банке — под «Да» (`on_value: yes`), как у якорей
    // сроков: тот же разбор `{status, date}`, что у `CaseDeadlineAnchors`.
    final date = isDateFollowUp
        ? CaseDeadlineAnchors.dateOf(facts, question.field)
        : null;

    return PlanAskAnswer(
      question: question.text,
      option: [
        for (final option in question.options)
          if (values.contains(option.value))
            _label(
              option.label,
              cutPrompt: isDateFollowUp && option.value == followUp.onValue,
            ),
      ].join(', '),
      dateLabel: date == null ? null : followUp?.label,
      date: date,
    );
  }

  /// Подпись варианта без точки на конце; [cutPrompt] — без подсказки
  /// после « — » (вариант с датой, а даты нет или её покажет подпись).
  static String _label(String label, {required bool cutPrompt}) {
    final prompt = label.indexOf(_promptSeparator);
    final short = cutPrompt && prompt > 0 ? label.substring(0, prompt) : label;
    final trimmed = short.trimRight();

    return trimmed.endsWith('.')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;
  }
}
