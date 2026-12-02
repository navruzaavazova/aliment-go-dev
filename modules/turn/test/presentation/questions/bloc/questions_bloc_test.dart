import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:reference/reference.dart';
import 'package:turn/domain/entities/answer_choice.dart';
import 'package:turn/domain/entities/answered_fact.dart';
import 'package:turn/domain/entities/question_round_outcome.dart';
import 'package:turn/domain/entities/questions_target.dart';
import 'package:turn/domain/entities/turn_target.dart';
import 'package:turn/domain/failures/questions_unavailable_failure.dart';
import 'package:turn/domain/services/answer_choice_validator.dart';
import 'package:turn/domain/usecases/load_question_round_use_case.dart';
import 'package:turn/domain/usecases/save_answers_draft_use_case.dart';
import 'package:turn/domain/usecases/submit_answers_use_case.dart';
import 'package:turn/presentation/questions/bloc/questions_bloc.dart';

import '../../../support/block_fixture.dart';
import '../../../support/memory_storage.dart';
import '../../../support/questions_fixture.dart';

class _MockLoadRound extends Mock implements LoadQuestionRoundUseCase {}

class _MockSaveDraft extends Mock implements SaveAnswersDraftUseCase {}

class _MockSubmit extends Mock implements SubmitAnswersUseCase {}

const _yes = {'yes'};

void main() {
  late _MockLoadRound loadRound;
  late _MockSaveDraft saveDraft;
  late _MockSubmit submit;

  final today = DateTime(2026, 10, 14);
  const target = RoundQuestionsTarget(
    TurnTarget(caseId: 'case-1', turnId: 'turn-1'),
  );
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
    clock: FixedClock(today),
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
        currentYear: 2026,
        today: today,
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
        QuestionsState(target: target, currentYear: 2026, today: today),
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
          QuestionsState(
            target: target,
            currentYear: 2026,
            today: today,
            phase: QuestionsPhase.error,
          ),
          QuestionsState(target: target, currentYear: 2026, today: today),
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

    test('«Продолжить» активна всегда, кроме отправки (D66)', () {
      expect(loaded().canSubmit, isTrue);
      expect(loaded(answered).canSubmit, isTrue);
      expect(loaded(answered).copyWith(isSubmitting: true).canSubmit, isFalse);
    });

    test('ошибки видны только после «Продолжить»', () {
      expect(loaded().errors.keys, ['q5_1', 'q7_2', 'q9_1']);
      expect(loaded().visibleErrors, isEmpty);
      expect(
        loaded().copyWith(showErrors: true).visibleErrors,
        loaded().errors,
      );
      expect(loaded(answered).errors, isEmpty);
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

    test('409 case_archived — тост и к делу (Д-112)', () async {
      whenSubmit().thenAnswer(
        (_) async => const Result.failure(CaseArchivedFailure()),
      );
      final bloc = build()..emit(loaded(answered));
      final commands = commandsOf(bloc);

      bloc.add(const QuestionsSubmitTapped());
      await pumpEventQueue();

      expect(commands, [isA<QuestionsCaseArchivedCommand>()]);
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

    test(
      'не на все ответили — ошибки, прокрутка к первой, запроса нет',
      () async {
        final bloc = build()
          ..emit(loaded(const {'q5_1': AnswerChoice.unknown()}));
        final commands = commandsOf(bloc);

        bloc.add(const QuestionsSubmitTapped());
        await pumpEventQueue();

        expect(bloc.state.showErrors, isTrue);
        expect(bloc.state.visibleErrors.keys, ['q7_2', 'q9_1']);
        expect(commands.single, isA<QuestionsScrollToCommand>());
        expect(
          (commands.single as QuestionsScrollToCommand).questionId,
          'q7_2',
        );
        verifyNever(() => submit(any()));
        await bloc.close();
      },
    );
  });

  test('«Назад» — к делу', () async {
    final bloc = build();
    final commands = commandsOf(bloc);

    bloc.add(const QuestionsBackTapped());
    await pumpEventQueue();

    expect(commands, [isA<QuestionsOpenCaseCommand>()]);
    await bloc.close();
  });

  group('группа 2 (D66)', () {
    QuestionsState loaded2([Map<String, AnswerChoice> choices = const {}]) =>
        QuestionsState(
          target: target,
          currentYear: 2026,
          today: today,
          phase: QuestionsPhase.questions,
          round: 2,
          questions: fixtureGroup2Round,
          choices: choices,
        );

    const period = AnswerPeriodDraft(from: '2022', to: '2024');

    blocTest<QuestionsBloc, QuestionsState>(
      'поля: ввод собирается по ключам, всё стёрто — без ответа',
      build: build,
      seed: loaded2,
      act: (bloc) => bloc
        ..add(
          const QuestionFieldChanged(
            questionId: 'q5_7',
            key: 'name',
            text: 'ООО',
          ),
        )
        ..add(
          const QuestionFieldChanged(
            questionId: 'q5_7',
            key: 'address',
            text: 'Москва',
          ),
        )
        ..add(
          const QuestionFieldChanged(questionId: 'q5_7', key: 'name', text: ''),
        )
        ..add(
          const QuestionFieldChanged(
            questionId: 'q5_7',
            key: 'address',
            text: '',
          ),
        ),
      expect: () => [
        loaded2(const {
          'q5_7': AnswerChoice.fields({'name': 'ООО'}),
        }),
        loaded2(const {
          'q5_7': AnswerChoice.fields({'name': 'ООО', 'address': 'Москва'}),
        }),
        loaded2(const {
          'q5_7': AnswerChoice.fields({'address': 'Москва'}),
        }),
        loaded2(),
      ],
    );

    blocTest<QuestionsBloc, QuestionsState>(
      'поля: «Не знаю» очищает и выключает ввод, повторное — снимает',
      build: build,
      seed: () => loaded2(const {
        'q5_7': AnswerChoice.fields({'name': 'ООО'}),
      }),
      act: (bloc) => bloc
        ..add(const QuestionUnknownTapped('q5_7'))
        ..add(
          const QuestionFieldChanged(
            questionId: 'q5_7',
            key: 'name',
            text: 'X',
          ),
        )
        ..add(const QuestionUnknownTapped('q5_7')),
      expect: () => [
        loaded2(const {'q5_7': AnswerChoice.unknown()}),
        loaded2(),
      ],
    );

    blocTest<QuestionsBloc, QuestionsState>(
      'раскрытие: период под «Да», «Да» ещё раз не стирает, «Нет» — стирает',
      build: build,
      seed: () => loaded2(const {
        'q5_9': AnswerChoice.values({'yes'}),
      }),
      act: (bloc) => bloc
        ..add(
          const QuestionPeriodChanged(
            questionId: 'q5_9',
            from: '2022',
            to: '2024',
          ),
        )
        ..add(const QuestionSingleSelected(questionId: 'q5_9', value: 'yes'))
        ..add(const QuestionSingleSelected(questionId: 'q5_9', value: 'no'))
        ..add(
          const QuestionPeriodChanged(questionId: 'q5_9', from: '2020', to: ''),
        ),
      expect: () => [
        loaded2(const {
          'q5_9': AnswerChoice.values({'yes'}, period: period),
        }),
        loaded2(const {
          'q5_9': AnswerChoice.values({'no'}),
        }),
      ],
    );

    blocTest<QuestionsBloc, QuestionsState>(
      '«Ничего из этого» снимает остальные, любой вариант — его',
      build: build,
      seed: () => loaded2(const {
        'q5_13': AnswerChoice.values({
          'driving_main_income',
          'disabled_debtor',
        }),
      }),
      act: (bloc) => bloc
        ..add(const QuestionMultiToggled(questionId: 'q5_13', value: 'none'))
        ..add(
          const QuestionMultiToggled(
            questionId: 'q5_13',
            value: 'driving_main_income',
          ),
        ),
      expect: () => [
        loaded2(const {
          'q5_13': AnswerChoice.values({'none'}),
        }),
        loaded2(const {
          'q5_13': AnswerChoice.values({'driving_main_income'}),
        }),
      ],
    );

    blocTest<QuestionsBloc, QuestionsState>(
      '«Ничего из этого» и «Не знаю»: последнее снимает предыдущее; '
      'при «Не знаю» варианты выключены',
      build: build,
      seed: () => loaded2(const {
        'q5_13': AnswerChoice.values({'none'}),
      }),
      act: (bloc) => bloc
        ..add(const QuestionUnknownTapped('q5_13'))
        ..add(const QuestionMultiToggled(questionId: 'q5_13', value: 'none'))
        ..add(const QuestionUnknownTapped('q5_13'))
        ..add(const QuestionMultiToggled(questionId: 'q5_13', value: 'none')),
      expect: () => [
        loaded2(const {'q5_13': AnswerChoice.unknown()}),
        loaded2(),
        loaded2(const {
          'q5_13': AnswerChoice.values({'none'}),
        }),
      ],
    );

    test('ошибки по видам', () {
      expect(loaded2().errors, const {
        'q5_7': QuestionAnswerError.requiredFieldEmpty,
        'q5_9': QuestionAnswerError.notAnswered,
        'q5_13': QuestionAnswerError.nothingSelected,
      });
      // Период необязателен (D67): «Да» без него — ответ полный.
      expect(
        loaded2(const {
          'q5_9': AnswerChoice.values({'yes'}),
        }).errors['q5_9'],
        isNull,
      );
    });

    blocTest<QuestionsBloc, QuestionsState>(
      '«По сегодня» стирает «По год», выключение оставляет его пустым (D67)',
      build: build,
      seed: () => loaded2(const {
        'q5_9': AnswerChoice.values(
          _yes,
          period: AnswerPeriodDraft(from: '2022', to: '2024'),
        ),
      }),
      act: (bloc) => bloc
        ..add(
          const QuestionPeriodChanged(
            questionId: 'q5_9',
            from: '2022',
            to: '2024',
            toToday: true,
          ),
        )
        ..add(
          const QuestionPeriodChanged(questionId: 'q5_9', from: '2022', to: ''),
        ),
      expect: () => [
        loaded2(const {
          'q5_9': AnswerChoice.values(
            _yes,
            period: AnswerPeriodDraft(from: '2022', toToday: true),
          ),
        }),
        loaded2(const {
          'q5_9': AnswerChoice.values(
            _yes,
            period: AnswerPeriodDraft(from: '2022'),
          ),
        }),
      ],
    );

    test('ввод пишется в черновик с задержкой, нажатие — сразу', () async {
      final bloc = build()
        ..emit(loaded2())
        ..add(
          const QuestionFieldChanged(
            questionId: 'q5_7',
            key: 'name',
            text: 'О',
          ),
        )
        ..add(
          const QuestionFieldChanged(
            questionId: 'q5_7',
            key: 'name',
            text: 'ОО',
          ),
        );
      await pumpEventQueue();
      verifyNever(() => saveDraft(any()));

      await Future<void>.delayed(
        QuestionsBloc.draftDelay + const Duration(milliseconds: 50),
      );
      verify(
        () => saveDraft(
          const AnswersDraftInput(
            turnId: 'turn-1',
            choices: {
              'q5_7': AnswerChoice.fields({'name': 'ОО'}),
            },
          ),
        ),
      ).called(1);

      bloc.add(const QuestionMultiToggled(questionId: 'q5_13', value: 'none'));
      await pumpEventQueue();
      verify(() => saveDraft(any())).called(1);
      await bloc.close();
    });

    test('ушли раньше задержки — ввод не теряется', () async {
      final bloc = build()
        ..emit(loaded2())
        ..add(
          const QuestionFieldChanged(
            questionId: 'q5_7',
            key: 'name',
            text: 'ООО',
          ),
        );
      await pumpEventQueue();

      await bloc.close();

      verify(() => saveDraft(any())).called(1);
    });
  });

  group('вопросы блока (D74)', () {
    const search = BlockQuestionsTarget(caseId: 'case-1', blockId: 'search');

    QuestionsBloc buildBlock() => QuestionsBloc(
      target: search,
      loadRound: loadRound,
      saveDraft: saveDraft,
      submitAnswers: submit,
      clock: FixedClock(today),
    );

    void whenBlock(List<Question> questions) => whenLoad().thenAnswer(
      (_) async => Result.success(
        QuestionRound(
          round: 1,
          questions: questions,
          blockId: 'search',
          block: fixtureSearchBank.block('search'),
        ),
      ),
    );

    test('всё отвечено в facts — сразу ход блока без ответов, на S6', () async {
      whenLoad().thenAnswer(
        (_) async => const Result.success(BlockAllAnswered('search')),
      );
      whenSubmit().thenAnswer((_) async => const Result.success('turn-9'));
      final bloc = buildBlock();
      final commands = commandsOf(bloc);

      bloc.add(const QuestionsRequested());
      await pumpEventQueue();

      expect(commands.single, isA<QuestionsOpenTurnCommand>());
      verify(
        () => submit(
          const SubmitAnswersParams(
            target: search,
            questions: [],
            choices: {},
            blockId: 'search',
          ),
        ),
      ).called(1);
      expect(bloc.state.phase, QuestionsPhase.loading);
      await bloc.close();
    });

    test('всё отвечено, нет сети — экран ошибки с «Повторить»', () async {
      whenLoad().thenAnswer(
        (_) async => const Result.success(BlockAllAnswered('search')),
      );
      whenSubmit().thenAnswer(
        (_) async => const Result.failure(NoConnectionFailure()),
      );
      final bloc = buildBlock()..add(const QuestionsRequested());
      await pumpEventQueue();

      expect(bloc.state.phase, QuestionsPhase.error);
      await bloc.close();
    });

    test('шаг-отметка (D89): скрытые вопросы набора уходят null', () async {
      const ask = BlockQuestionsTarget(
        caseId: 'case-1',
        blockId: 'arrest_sale',
        ask: ['q12_7'],
      );
      final set = fixtureQuestionnaireBank
          .questionsOf('arrest_sale')
          .where((q) => q.id != 'q12_1')
          .toList();
      whenLoad().thenAnswer(
        (_) async => Result.success(
          QuestionRound(
            round: 1,
            questions: set,
            choices: const {
              'q12_7': AnswerChoice.values({'yes'}),
              'q12_8': AnswerChoice.values({'no'}),
            },
            blockId: 'arrest_sale',
            onDemandIds: const {'q12_7', 'q12_8', 'q12_5', 'q12_9'},
          ),
        ),
      );
      whenSubmit().thenAnswer((_) async => const Result.success('turn-9'));
      final bloc =
          QuestionsBloc(
              target: ask,
              loadRound: loadRound,
              saveDraft: saveDraft,
              submitAnswers: submit,
              clock: FixedClock(today),
            )
            ..add(const QuestionsRequested())
            ..add(
              const QuestionSingleSelected(questionId: 'q12_7', value: 'no'),
            )
            ..add(const QuestionsSubmitTapped());
      await pumpEventQueue();

      final params =
          verify(() => submit(captureAny())).captured.single
              as SubmitAnswersParams;
      expect(params.questions.map((q) => q.id), ['q12_7']);
      expect(params.cleared.map((q) => q.id), [
        'q12_8',
        'q12_5',
        'q12_9',
        'q12_3',
        'q12_4',
      ]);
      await bloc.close();
    });

    test('вход в блок — скрытые не стираются', () async {
      whenBlock(fixtureSearchBank.questions);
      whenSubmit().thenAnswer((_) async => const Result.success('turn-9'));
      final bloc = buildBlock()
        ..add(const QuestionsRequested())
        ..add(const QuestionSingleSelected(questionId: 'q4_1', value: 'yes'))
        ..add(const QuestionsSubmitTapped());
      await pumpEventQueue();

      final params =
          verify(() => submit(captureAny())).captured.single
              as SubmitAnswersParams;
      expect(params.cleared, isEmpty);
      await bloc.close();
    });

    test('show_if: скрытый вопрос не проверяется и не уходит', () async {
      whenBlock(fixtureSearchBank.questions);
      whenSubmit().thenAnswer((_) async => const Result.success('turn-9'));
      final bloc = buildBlock()
        ..add(const QuestionsRequested())
        ..add(const QuestionSingleSelected(questionId: 'q4_1', value: 'yes'))
        ..add(const QuestionsSubmitTapped());
      await pumpEventQueue();

      expect(bloc.state.visibleQuestions.map((q) => q.id), ['q4_1']);
      final params =
          verify(() => submit(captureAny())).captured.single
              as SubmitAnswersParams;
      expect(params.questions.map((q) => q.id), ['q4_1']);
      expect(params.blockId, 'search');
      await bloc.close();
    });

    test(
      'show_if: «Нет» открывает зависимый — без ответа ошибка у него',
      () async {
        whenBlock(fixtureSearchBank.questions);
        final bloc = buildBlock();
        final commands = commandsOf(bloc);

        bloc
          ..add(const QuestionsRequested())
          ..add(const QuestionSingleSelected(questionId: 'q4_1', value: 'no'))
          ..add(const QuestionsSubmitTapped());
        await pumpEventQueue();

        expect(bloc.state.visibleErrors.keys, ['q4_2']);
        expect(
          (commands.single as QuestionsScrollToCommand).questionId,
          'q4_2',
        );
        verifyNever(() => submit(any()));
        await bloc.close();
      },
    );

    test(
      'раунд модели: зависимый при целевом в facts — виден, уходит',
      () async {
        whenLoad().thenAnswer(
          (_) async => Result.success(
            QuestionRound(
              round: 1,
              questions: [fixtureHidingSigns],
              blockId: 'search',
              block: fixtureSearchBank.block('search'),
              answeredInFacts: {
                'q4_1': AnsweredFact(
                  question: fixtureSearchBank['q4_1']!,
                  values: {'no'},
                ),
              },
            ),
          ),
        );
        whenSubmit().thenAnswer((_) async => const Result.success('turn-9'));
        final bloc = build()
          ..add(const QuestionsRequested())
          ..add(
            const QuestionSingleSelected(
              questionId: 'q4_2',
              value: 'self_hiding',
            ),
          )
          ..add(const QuestionsSubmitTapped());
        await pumpEventQueue();

        expect(bloc.state.visibleQuestions, [fixtureHidingSigns]);
        final params =
            verify(() => submit(captureAny())).captured.single
                as SubmitAnswersParams;
        expect(params.questions, [fixtureHidingSigns]);
        expect(params.blockId, 'search');
        await bloc.close();
      },
    );

    test('«Назад» — снять S7, а не к делу', () async {
      whenBlock(fixtureSearchBank.questions);
      final bloc = buildBlock();
      final commands = commandsOf(bloc);

      bloc.add(const QuestionsBackTapped());
      await pumpEventQueue();

      expect(commands, [isA<QuestionsCloseCommand>()]);
      await bloc.close();
    });

    test('дата и текст раскрытия — только под on_value', () async {
      whenLoad().thenAnswer(
        (_) async => Result.success(
          QuestionRound(
            round: 1,
            questions: [fixtureBlockBank['q15_2']!, fixtureBlockBank['q13_2']!],
            blockId: 'koap_5_35_1',
          ),
        ),
      );
      final bloc = buildBlock()
        ..add(const QuestionsRequested())
        ..add(
          const QuestionDateChanged(questionId: 'q15_2', text: '01.02.2026'),
        )
        ..add(const QuestionSingleSelected(questionId: 'q15_2', value: 'yes'))
        ..add(
          const QuestionDateChanged(questionId: 'q15_2', text: '04.03.2026'),
        )
        ..add(const QuestionMultiToggled(questionId: 'q13_2', value: 'other'))
        ..add(const QuestionTextChanged(questionId: 'q13_2', text: 'Платёж'))
        ..add(
          const QuestionMultiToggled(questionId: 'q13_2', value: 'arithmetic'),
        );
      await pumpEventQueue();

      expect(
        bloc.state.choices['q15_2'],
        const AnswerChoice.values({'yes'}, date: '04.03.2026'),
      );
      expect(
        bloc.state.choices['q13_2'],
        AnswerChoice.withText({'other', 'arithmetic'}, 'Платёж'),
      );

      bloc.add(const QuestionMultiToggled(questionId: 'q13_2', value: 'other'));
      await pumpEventQueue();

      // «Другое» снято — текст ушёл вместе с ним.
      expect(
        bloc.state.choices['q13_2'],
        const AnswerChoice.values({'arithmetic'}),
      );
      await bloc.close();
    });
  });
}
