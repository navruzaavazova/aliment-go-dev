import 'dart:async';

import 'package:case_data/case_data.dart';
import 'package:common_base/bloc.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';
import 'package:turn/domain/entities/answer_choice.dart';
import 'package:turn/domain/entities/question.dart';
import 'package:turn/domain/entities/question_round_outcome.dart';
import 'package:turn/domain/entities/turn_target.dart';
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
/// - Каждое изменение выбора сразу пишется в черновик хода: нажатия
///   дискретные, дебаунс не нужен. Сбой записи экран не останавливает.
/// - «Продолжить» — ход с ответами ([SubmitAnswersUseCase]) и на S6.
///   Нет сети — тост, ответы на месте.
class QuestionsBloc extends BaseBloc<QuestionsEvent, QuestionsState>
    with UiCommands<QuestionsCommand> {
  QuestionsBloc({
    required TurnTarget target,
    required this._loadRound,
    required this._saveDraft,
    required this._submitAnswers,
  }) : super(QuestionsState(target: target)) {
    on<QuestionsRequested>(_onRequested, transformer: droppable());
    on<QuestionSingleSelected>(_onSingleSelected);
    on<QuestionMultiToggled>(_onMultiToggled);
    on<QuestionUnknownTapped>(_onUnknownTapped);
    on<QuestionChooseTapped>(_onChooseTapped);
    // Второе нажатие, пока ответы уходят, — второй ход, которого не хотели.
    on<QuestionsSubmitTapped>(_onSubmitTapped, transformer: droppable());
    on<QuestionsBackTapped>(_onBackTapped);
  }

  final LoadQuestionRoundUseCase _loadRound;
  final SaveAnswersDraftUseCase _saveDraft;
  final SubmitAnswersUseCase _submitAnswers;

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
  ) => _choose(emit, event.questionId, AnswerChoice.values({event.value}));

  void _onMultiToggled(
    QuestionMultiToggled event,
    Emitter<QuestionsState> emit,
  ) {
    final current = state.choices[event.questionId];
    // После «Не знаю» отметка варианта — новый ответ с нуля.
    final values = current == null || current.isUnknown
        ? <String>{}
        : {...current.values};

    if (!values.remove(event.value)) values.add(event.value);

    _choose(
      emit,
      event.questionId,
      values.isEmpty ? null : AnswerChoice.values(values),
    );
  }

  void _onUnknownTapped(
    QuestionUnknownTapped event,
    Emitter<QuestionsState> emit,
  ) => _choose(emit, event.questionId, const AnswerChoice.unknown());

  void _onChooseTapped(
    QuestionChooseTapped event,
    Emitter<QuestionsState> emit,
  ) => _choose(emit, event.questionId, null);

  /// Новый выбор по вопросу; `null` — вопрос снова без ответа.
  void _choose(
    Emitter<QuestionsState> emit,
    String questionId,
    AnswerChoice? choice,
  ) {
    if (state.isSubmitting) return;

    final choices = Map<String, AnswerChoice>.of(state.choices);
    if (choice == null) {
      choices.remove(questionId);
    } else {
      choices[questionId] = choice;
    }

    emit(state.copyWith(choices: Map.unmodifiable(choices)));
    unawaited(
      Future<void>.sync(
        () => _saveDraft(
          AnswersDraftInput(turnId: state.target.turnId, choices: choices),
        ),
      ),
    );
  }

  Future<void> _onSubmitTapped(
    QuestionsSubmitTapped event,
    Emitter<QuestionsState> emit,
  ) async {
    if (!state.canSubmit) return;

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
      default:
        addUiCommand(const QuestionsSomethingWentWrongCommand());
    }
  }

  void _onBackTapped(QuestionsBackTapped event, Emitter<QuestionsState> emit) =>
      addUiCommand(const QuestionsOpenCaseCommand());
}
