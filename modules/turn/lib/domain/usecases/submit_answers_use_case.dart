import 'package:case_data/case_data.dart';
import 'package:collection/collection.dart';
import 'package:common_base/services.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';
import 'package:reference/reference.dart';
import 'package:turn/domain/entities/answer_choice.dart';
import 'package:turn/domain/entities/answers_draft.dart';
import 'package:turn/domain/entities/turn_target.dart';
import 'package:turn/domain/repository_interfaces/answers_draft_repository.dart';
import 'package:turn/domain/services/answer_choice_validator.dart';

/// «Продолжить» на S7: ход с ответами — `POST /turns` с `answers`.
/// Результат — `turn_id` хода, который S6 поллит дальше.
///
/// - «Не знаю» — `unknown`, если такой вариант есть у вопроса, иначе `null`
///   (AG-0014; правило одно для всех типов, решает банк). У `fields` —
///   `null` целиком (D66).
/// - Поля `fields` — объект по всем ключам банка, пустое — `null`; значения
///   обрезаны по краям. ПДн: в лог не пишутся.
/// - Раскрытие — `{status, period}`: `period` только при `follow_up.on_value`.
/// - Исключающий вариант в ответ не попадает: «Ничего из этого» — `[]`.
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
    final currentYear = _clock.now().year;
    final answers = [
      for (final question in params.questions)
        QuestionAnswer(
          questionId: question.id,
          value: _value(
            question,
            params.choices[question.id],
            currentYear: currentYear,
          ),
        ),
    ];

    final turnId = params.target.turnId;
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
        input: AnswersTurnInput(answers),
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
    required int currentYear,
  }) {
    final error = AnswerChoiceValidator.validate(
      question,
      choice,
      currentYear: currentYear,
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
        return const FollowUpAnswerValue(status: _unknown);
      }

      return hasUnknown
          ? const StringAnswerValue(_unknown)
          : const NullAnswerValue();
    }

    if (followUp != null) {
      final status = choice.values.single;

      return FollowUpAnswerValue(
        status: status,
        period: status == followUp.onValue
            ? AnswerChoiceValidator.parsePeriod(
                choice.period,
                currentYear: currentYear,
              )
            : null,
      );
    }

    return switch (question.type) {
      QuestionType.multi => StringListAnswerValue([
        // Порядок банка, а не порядок нажатий: одинаковый выбор — одинаковое
        // тело запроса. Исключающий вариант не уходит: он и есть `[]`.
        for (final option in question.options)
          if (!option.exclusive && choice.values.contains(option.value))
            option.value,
      ]),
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
}

/// Ход с вопросами, вопросы раунда в порядке экрана и выбор по ним.
class SubmitAnswersParams extends Equatable {
  const SubmitAnswersParams({
    required this.target,
    required this.questions,
    required this.choices,
  });

  /// Ход с `need_info`: его `turn_id` — ключ черновика.
  final TurnTarget target;

  final List<Question> questions;
  final Map<String, AnswerChoice> choices;

  @override
  List<Object?> get props => [target, questions, choices];
}
