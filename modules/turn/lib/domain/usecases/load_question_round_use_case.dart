import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:reference/reference.dart';
import 'package:turn/domain/entities/answer_choice.dart';
import 'package:turn/domain/entities/question_round_outcome.dart';
import 'package:turn/domain/entities/turn_target.dart';
import 'package:turn/domain/failures/questions_unavailable_failure.dart';
import 'package:turn/domain/repository_interfaces/answers_draft_repository.dart';

/// Раунд вопросов S7: ход перечитывается с сервера, а не берётся из
/// аргументов роута — экран переживает перезапуск и возврат из списка дел.
///
/// - Итог хода не `need_info` — [QuestionRoundGone], S7 ведёт к делу.
/// - Банк — из кэша; среди вопросов раунда есть id, которого в кэше нет, —
///   банк перезапрашивается. Не нашёлся и после этого — вопрос молча
///   пропускается; не осталось ни одного — [QuestionsUnavailableFailure].
/// - Выбор — из черновика этого хода.
/// - Сеть и прочее — `Result.failure`.
class LoadQuestionRoundUseCase
    extends UseCase<QuestionRoundOutcome, TurnTarget> {
  const LoadQuestionRoundUseCase({
    required this._turnRepository,
    required this._bankRepository,
    required this._draftRepository,
    required this._logger,
  });

  final TurnRepository _turnRepository;
  final QuestionBankRepository _bankRepository;
  final AnswersDraftRepository _draftRepository;
  final Logger _logger;

  @override
  Future<QuestionRoundOutcome> makeRequest(TurnTarget params) async {
    final snapshot = await _turnRepository.getTurn(
      caseId: params.caseId,
      turnId: params.turnId,
    );
    final turn = snapshot.turn;
    final result = turn.result;

    if (result is! NeedInfoTurnResult) return QuestionRoundGone(turn.status);

    final ids = result.questionIds;
    var bank = await _bankRepository.get();
    if (!_hasAll(bank, ids)) bank = await _bankRepository.get(refresh: true);

    final questions = [for (final id in ids) ?bank[id]];
    if (questions.length != ids.length) {
      _logger.warning(
        'Вопросов раунда нет в банке ${bank.version}: '
        '${ids.where((id) => bank[id] == null).join(', ')}',
      );
    }
    if (questions.isEmpty) throw const QuestionsUnavailableFailure();

    final draft = await _draftRepository.read(params.turnId);

    return QuestionRound(
      round: result.round,
      questions: List.unmodifiable(questions),
      choices: _validChoices(questions, draft?.choices ?? const {}),
    );
  }

  static bool _hasAll(QuestionBank bank, List<String> ids) =>
      ids.every((id) => bank[id] != null);

  /// Выбор из черновика, который ещё можно показать: по вопросам раунда,
  /// с вариантами и полями, которые есть в банке, и формы вида вопроса
  /// (D66). Остальное отбрасывается — банк мог обновиться между запусками,
  /// черновик мог остаться от другой формы вопроса.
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
          choice.fieldValues.isNotEmpty &&
          keys.containsAll(choice.fieldValues.keys);
    }

    final values = choice.values;
    final options = {for (final option in question.options) option.value};
    if (values.isEmpty ||
        choice.fieldValues.isNotEmpty ||
        !options.containsAll(values)) {
      return false;
    }
    if (choice.period != null &&
        (followUp == null || !values.contains(followUp.onValue))) {
      return false;
    }

    return switch (question.type) {
      QuestionType.single => values.length == 1,
      QuestionType.multi =>
        values.length == 1 || !_hasExclusive(question, values),
      _ => false,
    };
  }

  /// Среди отмеченных есть исключающий вариант.
  static bool _hasExclusive(Question question, Set<String> values) => question
      .options
      .any((option) => option.exclusive && values.contains(option.value));
}
