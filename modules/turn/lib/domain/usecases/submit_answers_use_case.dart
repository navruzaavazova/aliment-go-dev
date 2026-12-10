import 'package:case_data/case_data.dart';
import 'package:collection/collection.dart';
import 'package:common_base/services.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';
import 'package:reference/reference.dart';
import 'package:turn/domain/entities/answer_choice.dart';
import 'package:turn/domain/entities/answers_draft.dart';
import 'package:turn/domain/entities/questions_target.dart';
import 'package:turn/domain/repository_interfaces/answers_draft_repository.dart';
import 'package:turn/domain/services/answer_choice_validator.dart';

/// «Продолжить» на S7: ход с ответами — `POST /turns` с `answers`, у
/// вопросов спецблока — ход блока `{block_id, answers}` (D74), в том числе
/// пустой: всё отвечено в `facts`. Результат — `turn_id` хода, который S6
/// поллит дальше.
///
/// - «Не знаю» — `unknown`, если такой вариант есть у вопроса, иначе `null`
///   (AG-0014; правило одно для всех типов, решает банк). У `fields` —
///   `null` целиком (D66).
/// - Поля `fields` — объект по всем ключам банка, пустое — `null`; значения
///   обрезаны по краям. ПДн: в лог не пишутся.
/// - Раскрытие — `{status, period | date | text}` по виду (D66, D74),
///   `multi` с текстом — `{values, text}`: значение раскрытия только при
///   `follow_up.on_value`, пустое — `null`. Текст — ПДн, в лог не пишется.
/// - Исключающий вариант в ответ не попадает: «Ничего из этого» — `[]`.
/// - Шаг-отметка (D89): вопросы набора, скрытые `show_if`
///   ([SubmitAnswersParams.cleared]), — `null` после видимых: прежний ответ
///   в `facts` стирается.
/// - Неполный ответ (`AnswerChoiceValidator`) — `ArgumentError`: экран
///   с ошибками не отправляет.
/// - Ключ идемпотентности: тот же выбор, что уходил, — тот же ключ (ответ
///   `202` мог потеряться), другой — новый. Ключ и выбор записываются
///   в черновик **до** запроса. Правила S5 один в один.
/// - `202` — черновик хода стёрт: ответы теперь в деле.
/// - `409 turn_in_progress` — `turn_id` идущего хода, ключ забыт, выбор
///   на месте: ничего не создано.
/// - Сеть и прочее — `Result.failure`, черновик с ключом на месте.
class SubmitAnswersUseCase extends UseCase<String, SubmitAnswersParams> {
  const SubmitAnswersUseCase({
    required this._turnRepository,
    required this._draftRepository,
    required this._uuid,
    required this._clock,
  });

  final TurnRepository _turnRepository;
  final AnswersDraftRepository _draftRepository;
  final UuidGenerator _uuid;
  final AppClock _clock;

  static const _unknown = 'unknown';
  static const _choicesEquality = MapEquality<String, AnswerChoice>();

  @override
  Future<String> makeRequest(SubmitAnswersParams params) async {
    final today = _clock.now();
    final answers = [
      for (final question in params.questions)
        QuestionAnswer(
          questionId: question.id,
          value: _value(question, params.choices[question.id], today: today),
        ),
      for (final question in params.cleared)
        QuestionAnswer(questionId: question.id, value: const NullAnswerValue()),
    ];

    final turnId = params.target.draftKey;
    final stored = await _draftRepository.read(turnId);
    final storedKey = stored?.idempotencyKey;
    final sentChoices = stored?.sentChoices;
    final idempotencyKey =
        storedKey != null &&
            sentChoices != null &&
            _choicesEquality.equals(sentChoices, params.choices)
        ? storedKey
        : _uuid.v4();

    await _draftRepository.markSending(
      AnswersDraft(
        turnId: turnId,
        choices: params.choices,
        idempotencyKey: idempotencyKey,
        sentChoices: params.choices,
      ),
    );

    try {
      final newTurnId = await _turnRepository.createTurn(
        caseId: params.target.caseId,
        input: switch (params.blockId) {
          final blockId? => BlockTurnInput(blockId: blockId, answers: answers),
          null => AnswersTurnInput(answers),
        },
        idempotencyKey: idempotencyKey,
      );
      await _draftRepository.remove(turnId);

      return newTurnId;
    } on TurnInProgressFailure catch (failure) {
      await _draftRepository.forgetSending(turnId);

      return failure.turnId;
    }
  }

  /// Выбор → значение ответа. Неполный ответ сюда не доходит: экран
  /// с ошибками не отправляет.
  static AnswerValue _value(
    Question question,
    AnswerChoice? choice, {
    required DateTime today,
  }) {
    final error = AnswerChoiceValidator.validate(
      question,
      choice,
      currentYear: today.year,
      today: today,
    );
    if (choice == null || error != null) {
      throw ArgumentError.value(question.id, 'choices', 'Ответ неполный');
    }

    final followUp = question.supportedFollowUp;
    if (choice.isUnknown || !question.isAnswerable) {
      // Раскрытие, которое не показать: поле ждёт объект — только `null`.
      if (question.followUp != null && followUp == null) {
        return const NullAnswerValue();
      }
      final hasUnknown = question.options.any((o) => o.value == _unknown);
      if (followUp != null && hasUnknown) {
        return _followUp(followUp, _unknown, choice, today: today);
      }

      return hasUnknown
          ? const StringAnswerValue(_unknown)
          : const NullAnswerValue();
    }

    if (followUp != null && question.type == QuestionType.single) {
      return _followUp(followUp, choice.values.single, choice, today: today);
    }

    return switch (question.type) {
      QuestionType.multi => _multi(question, followUp, choice),
      QuestionType.fields => FieldsAnswerValue({
        for (final field in question.fields)
          field.key: switch (choice.fieldValues[field.key]?.trim()) {
            final String value when value.isNotEmpty => value,
            _ => null,
          },
      }),
      _ => StringAnswerValue(choice.values.single),
    };
  }

  /// `single` с раскрытием → `FollowUpAnswer` формы вида раскрытия:
  /// значение раскрытия — только при `on_value`.
  static AnswerValue _followUp(
    QuestionFollowUp followUp,
    String status,
    AnswerChoice choice, {
    required DateTime today,
  }) {
    final isOpen = status == followUp.onValue;

    return switch (followUp.kind) {
      QuestionFollowUpKind.monthPeriod => MonthFollowUpAnswerValue(
        status: status,
        period: isOpen
            ? AnswerChoiceValidator.parseMonthPeriod(
                choice.period,
                today: today,
              )
            : null,
      ),
      QuestionFollowUpKind.date => DateFollowUpAnswerValue(
        status: status,
        date: isOpen
            ? AnswerChoiceValidator.parseDate(choice.date, today: today)
            : null,
      ),
      QuestionFollowUpKind.text => TextFollowUpAnswerValue(
        status: status,
        text: isOpen ? _text(choice) : null,
      ),
      QuestionFollowUpKind.yearPeriod ||
      QuestionFollowUpKind.unknown => FollowUpAnswerValue(
        status: status,
        period: isOpen
            ? AnswerChoiceValidator.parsePeriod(
                choice.period,
                currentYear: today.year,
              )
            : null,
      ),
    };
  }

  /// `multi`: порядок банка, а не порядок нажатий — одинаковый выбор,
  /// одинаковое тело запроса. Исключающий вариант не уходит: он и есть
  /// `[]`. С раскрытием `text` — `MultiFollowUpAnswer` (D74).
  static AnswerValue _multi(
    Question question,
    QuestionFollowUp? followUp,
    AnswerChoice choice,
  ) {
    final values = [
      for (final option in question.options)
        if (!option.exclusive && choice.values.contains(option.value))
          option.value,
    ];
    if (followUp == null) return StringListAnswerValue(values);

    return MultiFollowUpAnswerValue(
      values: values,
      text: values.contains(followUp.onValue) ? _text(choice) : null,
    );
  }

  /// Текст раскрытия без пробелов по краям; пустой — `null`.
  static String? _text(AnswerChoice choice) => switch (choice.text?.trim()) {
    final String text when text.isNotEmpty => text,
    _ => null,
  };
}

/// Цель S7, видимые вопросы в порядке экрана и выбор по ним.
class SubmitAnswersParams extends Equatable {
  const SubmitAnswersParams({
    required this.target,
    required this.questions,
    required this.choices,
    this.blockId,
    this.cleared = const [],
  });

  /// Раунд хода или блок: ключ черновика — `draftKey`.
  final QuestionsTarget target;

  /// Только видимые: скрытые `show_if` не отвечаются (D74).
  final List<Question> questions;
  final Map<String, AnswerChoice> choices;

  /// Ход блока; `null` — ход с ответами раунда.
  final String? blockId;

  /// Скрытые `show_if` вопросы шага-отметки — уходят `null` (D89).
  final List<Question> cleared;

  @override
  List<Object?> get props => [target, questions, choices, blockId, cleared];
}
