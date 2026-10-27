import 'dart:async';

import 'package:case_data/case_data.dart';
import 'package:common_base/bloc.dart';
import 'package:common_base/utils.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';
import 'package:reference/reference.dart';
import 'package:turn/domain/entities/answer_choice.dart';
import 'package:turn/domain/entities/question_round_outcome.dart';
import 'package:turn/domain/entities/turn_target.dart';
import 'package:turn/domain/services/answer_choice_validator.dart';
import 'package:turn/domain/usecases/load_question_round_use_case.dart';
import 'package:turn/domain/usecases/save_answers_draft_use_case.dart';
import 'package:turn/domain/usecases/submit_answers_use_case.dart';

part 'questions_command.dart';
part 'questions_event.dart';
part 'questions_state.dart';

/// S7 · Уточняющие вопросы (SPEC AG-0011 §6).
///
/// - Раунд — перечитанный ход и банк вопросов ([LoadQuestionRoundUseCase]):
///   ход больше не ждёт ответов — к делу, вопросы не показать — экран
///   ошибки с «Повторить».
/// - Нажатие сразу пишется в черновик хода; ввод в поля и период — с
///   задержкой [draftDelay]: поля работодателя пишутся в keychain (D66).
///   Сбой записи экран не останавливает.
/// - «Продолжить» активна всегда: неполные ответы — ошибки у карточек и
///   прокрутка к первой (D66). Полные — ход с ответами
///   ([SubmitAnswersUseCase]) и на S6. Нет сети — тост, ответы на месте.
class QuestionsBloc extends BaseBloc<QuestionsEvent, QuestionsState>
    with UiCommands<QuestionsCommand> {
  QuestionsBloc({
    required TurnTarget target,
    required this._loadRound,
    required this._saveDraft,
    required this._submitAnswers,
    required AppClock clock,
    Duration draftDelay = QuestionsBloc.draftDelay,
  }) : _debouncer = Debouncer(delay: draftDelay),
       super(QuestionsState(target: target, currentYear: clock.now().year)) {
    on<QuestionsRequested>(_onRequested, transformer: droppable());
    on<QuestionSingleSelected>(_onSingleSelected);
    on<QuestionMultiToggled>(_onMultiToggled);
    on<QuestionFieldChanged>(_onFieldChanged);
    on<QuestionPeriodChanged>(_onPeriodChanged);
    on<QuestionUnknownTapped>(_onUnknownTapped);
    on<QuestionChooseTapped>(_onChooseTapped);
    // Второе нажатие, пока ответы уходят, — второй ход, которого не хотели.
    on<QuestionsSubmitTapped>(_onSubmitTapped, transformer: droppable());
    on<QuestionsBackTapped>(_onBackTapped);
  }

  /// Задержка записи черновика при вводе: не писать keychain на каждую
  /// букву.
  static const Duration draftDelay = Duration(milliseconds: 400);

  final LoadQuestionRoundUseCase _loadRound;
  final SaveAnswersDraftUseCase _saveDraft;
  final SubmitAnswersUseCase _submitAnswers;
  final Debouncer _debouncer;

  /// Выбор изменился после последней записи черновика.
  bool _isDraftDirty = false;

  Future<void> _onRequested(
    QuestionsRequested event,
    Emitter<QuestionsState> emit,
  ) async {
    emit(state.copyWith(phase: QuestionsPhase.loading));
    final result = await _loadRound(state.target);
    if (isClosed) return;

    result.fold(
      onSuccess: (outcome) => switch (outcome) {
        QuestionRound(:final round, :final questions, :final choices) => emit(
          state.copyWith(
            phase: QuestionsPhase.questions,
            round: round,
            questions: questions,
            choices: choices,
          ),
        ),
        QuestionRoundGone() => addUiCommand(const QuestionsOpenCaseCommand()),
      },
      onFailure: (failure) {
        switch (failure) {
          // Хода или дела нет — ждать на экране нечего.
          case TurnNotFoundFailure():
            addUiCommand(const QuestionsOpenCaseCommand());
          case UnauthorizedFailure() || RequestCancelledFailure():
            break;
          default:
            emit(state.copyWith(phase: QuestionsPhase.error));
        }
      },
    );
  }

  void _onSingleSelected(
    QuestionSingleSelected event,
    Emitter<QuestionsState> emit,
  ) {
    final current = state.choices[event.questionId];
    // Тот же вариант — раскрытие и введённый период на месте.
    if (current != null &&
        !current.isUnknown &&
        current.values.length == 1 &&
        current.values.contains(event.value)) {
      return;
    }

    // Другой вариант — раскрытие закрыто, период стёрт.
    _choose(emit, event.questionId, AnswerChoice.values({event.value}));
  }

  void _onMultiToggled(
    QuestionMultiToggled event,
    Emitter<QuestionsState> emit,
  ) {
    final question = _question(event.questionId);
    final current = state.choices[event.questionId];
    // «Не знаю» переключателем выключает варианты (D66).
    if (current != null && current.isUnknown && _isToggle(question)) return;

    // После «Не знаю» отметка варианта — новый ответ с нуля.
    final values = current == null || current.isUnknown
        ? <String>{}
        : {...current.values};
    final exclusive = {
      for (final option in question?.options ?? const <QuestionOption>[])
        if (option.exclusive) option.value,
    };

    if (!values.remove(event.value)) {
      // «Ничего из этого» снимает остальные, любой другой — его.
      if (exclusive.contains(event.value)) {
        values.clear();
      } else {
        values.removeAll(exclusive);
      }
      values.add(event.value);
    }

    _choose(
      emit,
      event.questionId,
      values.isEmpty ? null : AnswerChoice.values(values),
    );
  }

  void _onFieldChanged(
    QuestionFieldChanged event,
    Emitter<QuestionsState> emit,
  ) {
    final current = state.choices[event.questionId];
    // Поля выключены, пока отмечено «Не знаю».
    if (current != null && current.isUnknown) return;

    final fields = {...?current?.fieldValues, event.key: event.text}
      ..removeWhere((_, text) => text.isEmpty);

    _choose(
      emit,
      event.questionId,
      fields.isEmpty ? null : AnswerChoice.fields(fields),
      isTyping: true,
    );
  }

  void _onPeriodChanged(
    QuestionPeriodChanged event,
    Emitter<QuestionsState> emit,
  ) {
    final current = state.choices[event.questionId];
    final onValue = _question(event.questionId)?.supportedFollowUp?.onValue;
    // Раскрытие есть только под выбранным `on_value`.
    if (current == null ||
        onValue == null ||
        !current.values.contains(onValue)) {
      return;
    }

    _choose(
      emit,
      event.questionId,
      AnswerChoice.values(
        current.values,
        // «По сегодня» стирает «По год»: выключили — поле пустое, как на S4.4.
        period: AnswerPeriodDraft(
          from: event.from,
          to: event.toToday ? '' : event.to,
          toToday: event.toToday,
        ),
      ),
      isTyping: true,
    );
  }

  void _onUnknownTapped(
    QuestionUnknownTapped event,
    Emitter<QuestionsState> emit,
  ) {
    final isUnknown = state.choices[event.questionId]?.isUnknown ?? false;
    // Переключатель: повторное нажатие снимает «Не знаю».
    final isRelease = isUnknown && _isToggle(_question(event.questionId));

    _choose(
      emit,
      event.questionId,
      isRelease ? null : const AnswerChoice.unknown(),
    );
  }

  void _onChooseTapped(
    QuestionChooseTapped event,
    Emitter<QuestionsState> emit,
  ) => _choose(emit, event.questionId, null);

  Question? _question(String questionId) => state.questions
      .where((question) => question.id == questionId)
      .firstOrNull;

  /// «Не знаю» — переключатель: поля и «Ничего из этого» (макет AG-0027).
  static bool _isToggle(Question? question) =>
      question != null &&
      (question.type == QuestionType.fields ||
          AnswerChoiceValidator.hasExclusive(question));

  /// Новый выбор по вопросу; `null` — вопрос снова без ответа. Ввод
  /// ([isTyping]) пишется в черновик с задержкой, нажатие — сразу.
  void _choose(
    Emitter<QuestionsState> emit,
    String questionId,
    AnswerChoice? choice, {
    bool isTyping = false,
  }) {
    if (state.isSubmitting) return;

    final choices = Map<String, AnswerChoice>.of(state.choices);
    if (choice == null) {
      choices.remove(questionId);
    } else {
      choices[questionId] = choice;
    }

    emit(state.copyWith(choices: Map.unmodifiable(choices)));
    _isDraftDirty = true;
    if (isTyping) {
      _debouncer.run(_flushDraft);
    } else {
      _debouncer.cancel();
      _flushDraft();
    }
  }

  void _flushDraft() {
    if (!_isDraftDirty) return;

    _isDraftDirty = false;
    final input = AnswersDraftInput(
      turnId: state.target.turnId,
      choices: state.choices,
    );
    unawaited(Future<void>.sync(() => _saveDraft(input)));
  }

  Future<void> _onSubmitTapped(
    QuestionsSubmitTapped event,
    Emitter<QuestionsState> emit,
  ) async {
    if (!state.canSubmit) return;

    final errors = state.errors;
    if (errors.isNotEmpty) {
      emit(state.copyWith(showErrors: true));
      final first = state.questions.firstWhere(
        (question) => errors.containsKey(question.id),
      );
      addUiCommand(QuestionsScrollToCommand(first.id));

      return;
    }

    // Ввод уйдёт в черновик вместе с отправкой.
    _debouncer.cancel();
    _isDraftDirty = false;

    emit(state.copyWith(isSubmitting: true));
    final result = await _submitAnswers(
      SubmitAnswersParams(
        target: state.target,
        questions: state.questions,
        choices: state.choices,
      ),
    );
    if (isClosed) return;

    emit(state.copyWith(isSubmitting: false));
    result.fold(
      onSuccess: (turnId) => addUiCommand(QuestionsOpenTurnCommand(turnId)),
      onFailure: _onSubmitFailure,
    );
  }

  /// Сеть — тост, остальное — «что-то пошло не так»; ответы на месте.
  /// 401 разбирают `AuthInterceptor` и `SessionExpiredHandler`.
  void _onSubmitFailure(AppFailure failure) {
    switch (failure) {
      case NoConnectionFailure():
        addUiCommand(const QuestionsNoConnectionCommand());
      case UnauthorizedFailure() || RequestCancelledFailure():
        break;
      case TurnNotFoundFailure():
        addUiCommand(const QuestionsOpenCaseCommand());
      case CaseArchivedFailure():
        addUiCommand(const QuestionsCaseArchivedCommand());
      default:
        addUiCommand(const QuestionsSomethingWentWrongCommand());
    }
  }

  void _onBackTapped(QuestionsBackTapped event, Emitter<QuestionsState> emit) =>
      addUiCommand(const QuestionsOpenCaseCommand());

  @override
  Future<void> close() {
    _debouncer.cancel();
    // Ушли раньше задержки — ввод не теряется.
    if (!state.isSubmitting) _flushDraft();

    return super.close();
  }
}
