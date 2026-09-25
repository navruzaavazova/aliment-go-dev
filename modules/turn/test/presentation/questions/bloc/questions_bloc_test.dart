import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:turn/domain/entities/answer_choice.dart';
import 'package:turn/domain/entities/question_round_outcome.dart';
import 'package:turn/domain/entities/turn_target.dart';
import 'package:turn/domain/failures/questions_unavailable_failure.dart';
import 'package:turn/domain/usecases/load_question_round_use_case.dart';
import 'package:turn/domain/usecases/save_answers_draft_use_case.dart';
import 'package:turn/domain/usecases/submit_answers_use_case.dart';
import 'package:turn/presentation/questions/bloc/questions_bloc.dart';

import '../../../support/questions_fixture.dart';

class _MockLoadRound extends Mock implements LoadQuestionRoundUseCase {}

class _MockSaveDraft extends Mock implements SaveAnswersDraftUseCase {}

class _MockSubmit extends Mock implements SubmitAnswersUseCase {}

void main() {
  late _MockLoadRound loadRound;
  late _MockSaveDraft saveDraft;
  late _MockSubmit submit;

  const target = TurnTarget(caseId: 'case-1', turnId: 'turn-1');
  const answered = {
    'q5_1': AnswerChoice.values({'employed'}),
    'q7_2': AnswerChoice.unknown(),
    'q9_1': AnswerChoice.unknown(),
  };

  setUpAll(() {
    registerFallbackValue(target);
    registerFallbackValue(
      const AnswersDraftInput(turnId: 'turn-1', choices: {}),
    );
    registerFallbackValue(
      const SubmitAnswersParams(target: target, questions: [], choices: {}),
    );
  });

  setUp(() {
    loadRound = _MockLoadRound();
    saveDraft = _MockSaveDraft();
    submit = _MockSubmit();
    when(() => saveDraft(any()))
        .thenAnswer((_) async => const Result<AppFailure, void>.success(null));
  });

  QuestionsBloc build() => QuestionsBloc(
    target: target,
    loadRound: loadRound,
    saveDraft: saveDraft,
    submitAnswers: submit,
  );

  When<FutureOr<Result<AppFailure, QuestionRoundOutcome>>> whenLoad() =>
      when(() => loadRound(any()));

  void whenRound({Map<String, AnswerChoice> choices = const {}}) =>
      whenLoad().thenAnswer(
        (_) async => Result.success(
          QuestionRound(round: 2, questions: fixtureRound, choices: choices),
        ),
      );

  When<FutureOr<Result<AppFailure, String>>> whenSubmit() =>
      when(() => submit(any()));

  List<QuestionsCommand> commandsOf(QuestionsBloc bloc) {
    final commands = <QuestionsCommand>[];
    bloc.uiCommandsStream.listen(commands.add);

    return commands;
  }

  /// Загруженный раунд с выбором [choices].
  QuestionsState loaded([Map<String, AnswerChoice> choices = const {}]) =>
      QuestionsState(
        target: target,
        phase: QuestionsPhase.questions,
        round: 2,
        questions: fixtureRound,
        choices: choices,
      );

  group('загрузка', () {
    blocTest<QuestionsBloc, QuestionsState>(
      'раунд — карточки и выбор из черновика',
      setUp: () => whenRound(choices: const {'q9_1': AnswerChoice.unknown()}),
      build: build,
      act: (bloc) => bloc.add(const QuestionsRequested()),
      expect: () => [
        QuestionsState(target: target),
        loaded(const {'q9_1': AnswerChoice.unknown()}),
      ],
    );

    test('ход больше не ждёт ответов — к делу', () async {
      whenLoad().thenAnswer(
        (_) async =>
            const Result.success(QuestionRoundGone(TurnStatus.cancelled)),
      );
      final bloc = build();
      final commands = commandsOf(bloc);

      bloc.add(const QuestionsRequested());
      await pumpEventQueue();

      expect(commands, [isA<QuestionsOpenCaseCommand>()]);
      await bloc.close();
    });

    test('хода нет (404) — к делу', () async {
      whenLoad().thenAnswer(
        (_) async => const Result.failure(TurnNotFoundFailure()),
      );
      final bloc = build();
      final commands = commandsOf(bloc);

      bloc.add(const QuestionsRequested());
      await pumpEventQueue();

      expect(commands, [isA<QuestionsOpenCaseCommand>()]);
      await bloc.close();
    });

    for (final failure in <AppFailure>[
      const NoConnectionFailure(),
      const QuestionsUnavailableFailure(),
    ]) {
      blocTest<QuestionsBloc, QuestionsState>(
        '${failure.runtimeType} — экран ошибки, «Повторить» грузит заново',
        setUp: () =>
            whenLoad().thenAnswer((_) async => Result.failure(failure)),
        build: build,
        act: (bloc) async {
          bloc.add(const QuestionsRequested());
          await pumpEventQueue();
          whenRound();
          bloc.add(const QuestionsRequested());
        },
        skip: 1,
        expect: () => [
          QuestionsState(target: target, phase: QuestionsPhase.error),
          QuestionsState(target: target),
          loaded(),
        ],
      );
    }
  });

  group('выбор', () {
    blocTest<QuestionsBloc, QuestionsState>(
      'один ответ — вариант, повторный выбор меняет его; каждое — в черновик',
      build: build,
      seed: loaded,
      act: (bloc) => bloc
        ..add(
          const QuestionSingleSelected(questionId: 'q5_1', value: 'employed'),
        )
        ..add(
          const QuestionSingleSelected(questionId: 'q5_1', value: 'unemployed'),
        ),
      expect: () => [
        loaded(const {
          'q5_1': AnswerChoice.values({'employed'}),
        }),
        loaded(const {
          'q5_1': AnswerChoice.values({'unemployed'}),
        }),
      ],
      verify: (_) {
        verify(
          () => saveDraft(
            const AnswersDraftInput(
              turnId: 'turn-1',
              choices: {
                'q5_1': AnswerChoice.values({'unemployed'}),
              },
            ),
          ),
        ).called(1);
      },
    );

    blocTest<QuestionsBloc, QuestionsState>(
      'несколько ответов — отметить, снять; снято всё — вопрос без ответа',
      build: build,
      seed: loaded,
      act: (bloc) => bloc
        ..add(
          const QuestionMultiToggled(questionId: 'q7_2', value: 'no_search'),
        )
        ..add(
          const QuestionMultiToggled(questionId: 'q7_2', value: 'no_arrest'),
        )
        ..add(
          const QuestionMultiToggled(questionId: 'q7_2', value: 'no_search'),
        )
        ..add(
          const QuestionMultiToggled(questionId: 'q7_2', value: 'no_arrest'),
        ),
      expect: () => [
        loaded(const {
          'q7_2': AnswerChoice.values({'no_search'}),
        }),
        loaded(const {
          'q7_2': AnswerChoice.values({'no_search', 'no_arrest'}),
        }),
        loaded(const {
          'q7_2': AnswerChoice.values({'no_arrest'}),
        }),
        loaded(),
      ],
    );

    blocTest<QuestionsBloc, QuestionsState>(
      '«Не знаю», затем вариант — новый ответ с нуля; «Выбрать» снимает',
      build: build,
      seed: () => loaded(const {
        'q7_2': AnswerChoice.values({'no_search'}),
      }),
      act: (bloc) => bloc
        ..add(const QuestionUnknownTapped('q7_2'))
        ..add(
          const QuestionMultiToggled(questionId: 'q7_2', value: 'no_arrest'),
        )
        ..add(const QuestionUnknownTapped('q7_2'))
        ..add(const QuestionChooseTapped('q7_2')),
      expect: () => [
        loaded(const {'q7_2': AnswerChoice.unknown()}),
        loaded(const {
          'q7_2': AnswerChoice.values({'no_arrest'}),
        }),
        loaded(const {'q7_2': AnswerChoice.unknown()}),
        loaded(),
      ],
    );

    test('«Продолжить» — только когда ответ есть у каждого вопроса', () {
      expect(loaded().canSubmit, isFalse);
      expect(
        loaded(const {
          'q5_1': AnswerChoice.values({'employed'}),
          'q7_2': AnswerChoice.unknown(),
        }).canSubmit,
        isFalse,
      );
      expect(loaded(answered).canSubmit, isTrue);
      expect(loaded(answered).copyWith(isSubmitting: true).canSubmit, isFalse);
    });

    blocTest<QuestionsBloc, QuestionsState>(
      'пока ответы уходят, выбор не меняется',
      build: build,
      seed: () => loaded(answered).copyWith(isSubmitting: true),
      act: (bloc) => bloc.add(const QuestionChooseTapped('q5_1')),
      expect: () => <QuestionsState>[],
    );
  });

  group('«Продолжить»', () {
    test('принято — на S6 к новому ходу, ответы ушли как есть', () async {
      whenSubmit().thenAnswer((_) async => const Result.success('turn-2'));
      final bloc = build()..emit(loaded(answered));
      final commands = commandsOf(bloc);

      bloc.add(const QuestionsSubmitTapped());
      await pumpEventQueue();

      expect(commands.single, isA<QuestionsOpenTurnCommand>());
      expect((commands.single as QuestionsOpenTurnCommand).turnId, 'turn-2');
      verify(
        () => submit(
          SubmitAnswersParams(
            target: target,
            questions: fixtureRound,
            choices: answered,
          ),
        ),
      ).called(1);
      expect(bloc.state.isSubmitting, isFalse);
      await bloc.close();
    });

    test('нет сети — тост, ответы на месте', () async {
      whenSubmit().thenAnswer(
        (_) async => const Result.failure(NoConnectionFailure()),
      );
      final bloc = build()..emit(loaded(answered));
      final commands = commandsOf(bloc);

      bloc.add(const QuestionsSubmitTapped());
      await pumpEventQueue();

      expect(commands, [isA<QuestionsNoConnectionCommand>()]);
      expect(bloc.state, loaded(answered));
      await bloc.close();
    });

    test('сервер не принял — «что-то пошло не так»', () async {
      whenSubmit().thenAnswer(
        (_) async => Result.failure(UnhandledFailure('boom', StackTrace.empty)),
      );
      final bloc = build()..emit(loaded(answered));
      final commands = commandsOf(bloc);

      bloc.add(const QuestionsSubmitTapped());
      await pumpEventQueue();

      expect(commands, [isA<QuestionsSomethingWentWrongCommand>()]);
      await bloc.close();
    });

    test('не на все ответили — запроса нет', () async {
      final bloc = build()
        ..emit(loaded())
        ..add(const QuestionsSubmitTapped());
      await pumpEventQueue();

      verifyNever(() => submit(any()));
      await bloc.close();
    });
  });

  test('«Назад» — к делу', () async {
    final bloc = build();
    final commands = commandsOf(bloc);

    bloc.add(const QuestionsBackTapped());
    await pumpEventQueue();

    expect(commands, [isA<QuestionsOpenCaseCommand>()]);
    await bloc.close();
  });
}
