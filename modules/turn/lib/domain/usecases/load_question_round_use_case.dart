import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:reference/reference.dart';
import 'package:turn/domain/entities/answer_choice.dart';
import 'package:turn/domain/entities/answered_fact.dart';
import 'package:turn/domain/entities/question_round_outcome.dart';
import 'package:turn/domain/entities/questions_target.dart';
import 'package:turn/domain/failures/questions_unavailable_failure.dart';
import 'package:turn/domain/repository_interfaces/answers_draft_repository.dart';
import 'package:turn/domain/services/block_question_rules.dart';

/// Вопросы S7 по цели экрана.
///
/// **Раунд хода** — ход перечитывается с сервера, а не берётся из
/// аргументов роута: экран переживает перезапуск и возврат из списка дел.
/// - Итог хода не `need_info` — [QuestionRoundGone], S7 ведёт к делу.
/// - Банк — из кэша; среди вопросов раунда есть id, которого в кэше нет, —
///   банк перезапрашивается. Не нашёлся и после этого — вопрос молча
///   пропускается; не осталось ни одного — [QuestionsUnavailableFailure].
/// - `need_info` с `block_id` — раунд блока (D74): модель спрашивает только
///   неотвеченное, поэтому вопросы блока, отвеченные в `facts`, нужны для
///   `show_if` зависимых — дело перечитывается. Дело не загрузилось —
///   ошибка, как у хода: без `facts` зависимый скрылся бы (ревью AG-0037).
/// - Видимых по `show_if` вопросов раунда нет — [QuestionsUnavailableFailure]:
///   пустой S7 отправил бы ход без ответов, о которых модель спрашивала.
///
/// **Вопросы блока** без хода (AG-0037, D74) — из банка и дела:
/// - блока нет в банке и после перезапроса или у него нет вопросов —
///   [QuestionsUnavailableFailure];
/// - отвеченные в `facts` отбрасываются (architecture §7.4); не осталось
///   видимых — [BlockAllAnswered]: S7 пропускается, сразу ход;
/// - вопросы `on_reply` (AG-0043, D75) не задаются ни при входе, ни при
///   «Пройти заново»: их задаёт модель, когда пришёл ответ, — раундом хода;
///   вопросы `on_demand` (D89) — тоже: их задаёт только шаг-отметка;
/// - «Пройти заново» — все вопросы блока, прежние ответы из `facts`;
/// - ход после ответа ([BlockQuestionsTarget.afterReply], П8) — сразу
///   [BlockAllAnswered] без банка и дела: что спросить, решает модель
///   (`need_info` с `block_id` — обычный раунд S7).
///
/// **Шаг-отметка** ([BlockQuestionsTarget.isAsk], D89) — вопросы `ask`
/// и зависимые от них по `show_if` (`BlockQuestionRules.askSet`), все
/// заново: выбор — из `facts`, поверх — черновик; `BlockAllAnswered` не
/// бывает. Вопросов отметки нет в банке и после перезапроса или ни один
/// не виден — [QuestionsUnavailableFailure].
///
/// `show_if` по вопросу `on_demand`, которого нет ни в ходе, ни в `facts`,
/// не проверяется, если не скрыт сам целевой по своей цепочке (D89, ревью
/// AG-0054): раунд несёт вопросы `on_demand` блока, а при входе и «Пройти
/// заново» — и их ответы из `facts` для `show_if`.
///
/// Выбор — из черновика цели; у «Пройти заново» он поверх ответов `facts`.
/// Сеть и прочее — `Result.failure`.
class LoadQuestionRoundUseCase
    extends UseCase<QuestionRoundOutcome, QuestionsTarget> {
  const LoadQuestionRoundUseCase({
    required this._turnRepository,
    required this._caseRepository,
    required this._bankRepository,
    required this._draftRepository,
    required this._logger,
  });

  final TurnRepository _turnRepository;
  final CaseRepository _caseRepository;
  final QuestionBankRepository _bankRepository;
  final AnswersDraftRepository _draftRepository;
  final Logger _logger;

  @override
  Future<QuestionRoundOutcome> makeRequest(QuestionsTarget params) =>
      switch (params) {
        final RoundQuestionsTarget target => _round(target),
        final BlockQuestionsTarget target => _block(target),
      };

  Future<QuestionRoundOutcome> _round(RoundQuestionsTarget target) async {
    final snapshot = await _turnRepository.getTurn(
      caseId: target.turn.caseId,
      turnId: target.turn.turnId,
    );
    final turn = snapshot.turn;
    final result = turn.result;

    if (result is! NeedInfoTurnResult) return QuestionRoundGone(turn.status);

    final ids = result.questionIds;
    final blockId = result.blockId;
    var bank = await _bankRepository.get();
    if (!_hasAll(bank, ids) || !_hasBlock(bank, blockId)) {
      bank = await _bankRepository.get(refresh: true);
    }
    final block = bank.block(blockId);
    final onDemand = _onDemand(bank, blockId);

    final questions = [for (final id in ids) ?bank[id]];
    if (questions.length != ids.length) {
      _logger.warning(
        'Вопросов раунда нет в банке ${bank.version}: '
        '${ids.where((id) => bank[id] == null).join(', ')}',
      );
    }
    if (questions.isEmpty) throw const QuestionsUnavailableFailure();

    final answered = blockId == null
        ? const <String, AnsweredFact>{}
        : await _answeredInRound(target.caseId, bank, blockId, ids);
    final draft = await _draftRepository.read(target.draftKey);
    final choices = _validChoices(questions, draft?.choices ?? const {});

    final visible = BlockQuestionRules.visibleQuestions(
      questions,
      choices,
      answeredInFacts: answered,
      onDemand: onDemand,
    );
    if (visible.isEmpty) {
      _logger.warning(
        'Вопросы раунда ${ids.join(', ')} скрыты show_if — показать нечего',
      );
      throw const QuestionsUnavailableFailure();
    }

    return QuestionRound(
      round: result.round,
      questions: List.unmodifiable(questions),
      choices: choices,
      blockId: blockId,
      block: block,
      answeredInFacts: answered,
      onDemand: onDemand,
    );
  }

  /// Вопросы блока [blockId], отвеченные в `facts` и не заданные в раунде
  /// [askedIds]. Дело не загрузилось — ошибка наверх.
  Future<Map<String, AnsweredFact>> _answeredInRound(
    String caseId,
    QuestionBank bank,
    String blockId,
    List<String> askedIds,
  ) async {
    final facts = (await _caseRepository.getCase(caseId: caseId)).rawFacts;
    final notAsked = [
      for (final question in bank.questionsOf(blockId))
        if (!askedIds.contains(question.id)) question,
    ];

    return BlockQuestionRules.answeredInFacts(notAsked, facts);
  }

  Future<QuestionRoundOutcome> _block(BlockQuestionsTarget target) async {
    if (target.afterReply) return BlockAllAnswered(target.blockId);

    var bank = await _bankRepository.get();
    if (bank.block(target.blockId) == null || !_hasAll(bank, target.ask)) {
      bank = await _bankRepository.get(refresh: true);
    }
    final block = bank.block(target.blockId);
    if (target.isAsk) return _ask(target, bank, block);

    final onDemand = _onDemand(bank, target.blockId);
    final all = [
      for (final question in bank.questionsOf(target.blockId))
        if (!question.onReply && !question.onDemand) question,
    ];
    if (block == null || all.isEmpty) {
      _logger.warning('Блока ${target.blockId} нет в банке ${bank.version}');
      throw const QuestionsUnavailableFailure();
    }

    final facts = (await _caseRepository.getCase(caseId: target.caseId))
        .rawFacts;
    final answered = target.isRestart
        ? const <String, AnsweredFact>{}
        : BlockQuestionRules.answeredInFacts(all, facts);
    final questions = List<Question>.unmodifiable([
      for (final question in all)
        if (!answered.containsKey(question.id)) question,
    ]);
    // Ответы «по кнопке» из `facts` — для `show_if` вопросов входа и при
    // «Пройти заново»: их не задают, но по ним скрыт зависимый (ревью
    // AG-0054). В плашку «Часть ответов уже есть» не идут.
    final forShowIf = Map<String, AnsweredFact>.unmodifiable({
      ...answered,
      ...BlockQuestionRules.answeredInFacts(onDemand.values, facts),
    });

    final draft = await _draftRepository.read(target.draftKey);
    final choices = _validChoices(questions, {
      if (target.isRestart)
        for (final question in questions)
          question.id: ?BlockQuestionRules.choiceFromFacts(question, facts),
      ...?draft?.choices,
    });

    final visible = BlockQuestionRules.visibleQuestions(
      questions,
      choices,
      answeredInFacts: forShowIf,
      onDemand: onDemand,
    );
    if (visible.isEmpty) return BlockAllAnswered(target.blockId);

    return QuestionRound(
      round: 1,
      questions: questions,
      choices: choices,
      blockId: block.id,
      block: block,
      answeredInFacts: forShowIf,
      hasSkipped: answered.isNotEmpty,
      onDemand: onDemand,
    );
  }

  /// Шаг-отметка (D89): вопросы `ask` с зависимыми, все заново.
  Future<QuestionRoundOutcome> _ask(
    BlockQuestionsTarget target,
    QuestionBank bank,
    QuestionBlock? block,
  ) async {
    final blockQuestions = bank.questionsOf(target.blockId);
    final questions = BlockQuestionRules.askSet(blockQuestions, target.ask);
    if (block == null || questions.isEmpty) {
      _logger.warning(
        'Вопросов отметки ${target.ask.join(', ')} блока ${target.blockId} '
        'нет в банке ${bank.version}',
      );
      throw const QuestionsUnavailableFailure();
    }

    final facts = (await _caseRepository.getCase(caseId: target.caseId))
        .rawFacts;
    // Вне отметки — для `show_if` её вопросов по ответам из `facts`.
    final outside = [
      for (final question in blockQuestions)
        if (!questions.contains(question)) question,
    ];
    final answered = BlockQuestionRules.answeredInFacts(outside, facts);
    final draft = await _draftRepository.read(target.draftKey);
    final choices = _validChoices(questions, {
      for (final question in questions)
        question.id: ?BlockQuestionRules.choiceFromFacts(question, facts),
      ...?draft?.choices,
    });
    final onDemand = _onDemand(bank, target.blockId);

    final visible = BlockQuestionRules.visibleQuestions(
      questions,
      choices,
      answeredInFacts: answered,
      onDemand: onDemand,
    );
    if (visible.isEmpty) {
      _logger.warning(
        'Вопросы отметки ${target.ask.join(', ')} скрыты show_if — '
        'показать нечего',
      );
      throw const QuestionsUnavailableFailure();
    }

    return QuestionRound(
      round: 1,
      questions: questions,
      choices: choices,
      blockId: block.id,
      block: block,
      answeredInFacts: answered,
      onDemand: onDemand,
    );
  }

  /// Вопросы «по кнопке» блока [blockId] по id (D89); блока нет — пусто.
  static Map<String, Question> _onDemand(QuestionBank bank, String? blockId) =>
      blockId == null
      ? const {}
      : {
          for (final question in bank.questionsOf(blockId))
            if (question.onDemand) question.id: question,
        };

  static bool _hasAll(QuestionBank bank, List<String> ids) =>
      ids.every((id) => bank[id] != null);

  /// Блока раунда нет в кэше — банк старше хода.
  static bool _hasBlock(QuestionBank bank, String? blockId) =>
      blockId == null || bank.block(blockId) != null;

  /// Выбор из черновика, который ещё можно показать: по вопросам раунда,
  /// с вариантами и полями, которые есть в банке, и формы вида вопроса
  /// (D66, D74). Остальное отбрасывается — банк мог обновиться между
  /// запусками, черновик мог остаться от другой формы вопроса.
  static Map<String, AnswerChoice> _validChoices(
    List<Question> questions,
    Map<String, AnswerChoice> stored,
  ) => {
    for (final question in questions)
      if (stored[question.id] case final choice?)
        if (_fits(question, choice)) question.id: choice,
  };

  static bool _fits(Question question, AnswerChoice choice) {
    final followUp = question.supportedFollowUp;
    // У раскрытия «Не знаю» — вариант, а не ссылка: отметку ссылкой
    // карточка не покажет.
    if (choice.isUnknown) return followUp == null;
    // Вопрос без ввода отвечается только «Не знаю».
    if (!question.isAnswerable) return false;

    if (question.type == QuestionType.fields) {
      final keys = {for (final field in question.fields) field.key};

      return choice.values.isEmpty &&
          choice.period == null &&
          choice.date == null &&
          choice.fieldValues.isNotEmpty &&
          keys.containsAll(choice.fieldValues.keys);
    }

    final values = choice.values;
    final options = {for (final option in question.options) option.value};
    if (values.isEmpty || !options.containsAll(values)) return false;
    if (!_fitsFollowUp(followUp, choice)) return false;

    return switch (question.type) {
      QuestionType.single => values.length == 1,
      QuestionType.multi =>
        values.length == 1 || !_hasExclusive(question, values),
      _ => false,
    };
  }

  /// Раскрытие черновика — того вида, что у вопроса, и только под
  /// `on_value`; текст — только у раскрытия `text`.
  static bool _fitsFollowUp(QuestionFollowUp? followUp, AnswerChoice choice) {
    final isOpen = followUp != null && choice.values.contains(followUp.onValue);
    final kind = isOpen ? followUp.kind : null;
    final fieldKeys = choice.fieldValues.keys;

    return (choice.period == null ||
            kind == QuestionFollowUpKind.yearPeriod ||
            kind == QuestionFollowUpKind.monthPeriod) &&
        (choice.date == null || kind == QuestionFollowUpKind.date) &&
        (fieldKeys.isEmpty ||
            (kind == QuestionFollowUpKind.text &&
                fieldKeys.every((key) => key == AnswerChoice.textKey)));
  }

  /// Среди отмеченных есть исключающий вариант.
  static bool _hasExclusive(Question question, Set<String> values) => question
      .options
      .any((option) => option.exclusive && values.contains(option.value));
}
