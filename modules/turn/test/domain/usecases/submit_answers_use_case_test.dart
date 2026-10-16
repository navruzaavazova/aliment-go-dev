import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:common_base/services.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:reference/reference.dart';
import 'package:turn/data/repository/answers_draft_repository_impl.dart';
import 'package:turn/domain/entities/answer_choice.dart';
import 'package:turn/domain/entities/answers_draft.dart';
import 'package:turn/domain/entities/turn_target.dart';
import 'package:turn/domain/usecases/submit_answers_use_case.dart';

import '../../support/memory_storage.dart';
import '../../support/questions_fixture.dart';

class _MockTurnRepository extends Mock implements TurnRepository {}

class _SequentialUuid implements UuidGenerator {
  int _next = 0;

  @override
  String v4() => 'key-${++_next}';
}

/// «Да» раскрытия (D66).
const _yes = {'yes'};

void main() {
  late _MockTurnRepository turns;
  late AnswersDraftRepositoryImpl drafts;
  late SubmitAnswersUseCase useCase;

  const target = TurnTarget(caseId: 'case-1', turnId: 'turn-1');
  final bank = fixtureBank;
  final questions = [bank['q5_1']!, bank['q7_2']!, bank['q9_1']!];

  const choices = {
    'q5_1': AnswerChoice.unknown(),
    'q7_2': AnswerChoice.values({'no_arrest', 'no_search'}),
    'q9_1': AnswerChoice.unknown(),
  };

  setUpAll(() => registerFallbackValue(const MessageTurnInput('')));

  setUp(() {
    turns = _MockTurnRepository();
    drafts = AnswersDraftRepositoryImpl(
      localStorage: MemoryLocalStorage(),
      secureStorage: MemorySecureStorage(),
      logger: MockLogger(),
    );
    useCase = SubmitAnswersUseCase(
      turnRepository: turns,
      draftRepository: drafts,
      uuid: _SequentialUuid(),
      clock: FixedClock(DateTime(2026, 10, 14)),
    );
  });

  When<Future<String>> whenCreate() => when(
    () => turns.createTurn(
      caseId: any(named: 'caseId'),
      input: any(named: 'input'),
      idempotencyKey: any(named: 'idempotencyKey'),
    ),
  );

  Future<Result<AppFailure, String>> submit([
    Map<String, AnswerChoice> selected = choices,
    List<Question>? asked,
  ]) async => useCase(
    SubmitAnswersParams(
      target: target,
      questions: asked ?? questions,
      choices: selected,
    ),
  );

  List<String> sentKeys() => verify(
    () => turns.createTurn(
      caseId: 'case-1',
      input: any(named: 'input'),
      idempotencyKey: captureAny(named: 'idempotencyKey'),
    ),
  ).captured.cast<String>();

  test('202 — ответы по правилам банка, черновик стёрт', () async {
    whenCreate().thenAnswer((_) async => 'turn-2');

    final result = await submit();

    expect(result, const Result<AppFailure, String>.success('turn-2'));
    verify(
      () => turns.createTurn(
        caseId: 'case-1',
        input: const AnswersTurnInput([
          // «Не знаю» при варианте unknown в банке.
          QuestionAnswer(
            questionId: 'q5_1',
            value: StringAnswerValue('unknown'),
          ),
          // multi — в порядке банка, а не нажатий.
          QuestionAnswer(
            questionId: 'q7_2',
            value: StringListAnswerValue(['no_search', 'no_arrest']),
          ),
          // Неподдерживаемый тип без unknown — null.
          QuestionAnswer(questionId: 'q9_1', value: NullAnswerValue()),
        ]),
        idempotencyKey: 'key-1',
      ),
    ).called(1);
    expect(await drafts.read('turn-1'), isNull);
  });

  test('single — value выбранного варианта', () async {
    whenCreate().thenAnswer((_) async => 'turn-2');

    await submit(
      const {
        'q5_1': AnswerChoice.values({'employed'}),
      },
      [bank['q5_1']!],
    );

    verify(
      () => turns.createTurn(
        caseId: 'case-1',
        input: const AnswersTurnInput([
          QuestionAnswer(
            questionId: 'q5_1',
            value: StringAnswerValue('employed'),
          ),
        ]),
        idempotencyKey: 'key-1',
      ),
    ).called(1);
  });

  test('multi «Не знаю» без unknown в банке — null', () async {
    whenCreate().thenAnswer((_) async => 'turn-2');

    await submit(const {'q7_2': AnswerChoice.unknown()}, [bank['q7_2']!]);

    verify(
      () => turns.createTurn(
        caseId: 'case-1',
        input: const AnswersTurnInput([
          QuestionAnswer(questionId: 'q7_2', value: NullAnswerValue()),
        ]),
        idempotencyKey: 'key-1',
      ),
    ).called(1);
  });

  test('ключ и выбор записаны до запроса', () async {
    AnswersDraft? duringRequest;
    whenCreate().thenAnswer((_) async {
      duringRequest = await drafts.read('turn-1');

      return 'turn-2';
    });

    await submit();

    expect(
      duringRequest,
      const AnswersDraft(
        turnId: 'turn-1',
        choices: choices,
        idempotencyKey: 'key-1',
        sentChoices: choices,
      ),
    );
  });

  test('нет сети — ошибка, черновик с ключом на месте', () async {
    whenCreate().thenThrow(const NoConnectionFailure());

    final result = await submit();

    expect(
      result.fold(onSuccess: (_) => null, onFailure: (failure) => failure),
      isA<NoConnectionFailure>(),
    );
    expect((await drafts.read('turn-1'))?.idempotencyKey, 'key-1');
  });

  test('повтор того же выбора — тот же ключ, другой — новый', () async {
    whenCreate().thenThrow(const NoConnectionFailure());

    await submit();
    await submit();
    await submit({
      ...choices,
      'q5_1': const AnswerChoice.values({'employed'}),
    });

    expect(sentKeys(), ['key-1', 'key-1', 'key-2']);
  });

  test(
    '409 turn_in_progress — идущий ход, ключ забыт, выбор на месте',
    () async {
      whenCreate().thenThrow(const TurnInProgressFailure(turnId: 'turn-3'));

      final result = await submit();

      expect(result, const Result<AppFailure, String>.success('turn-3'));
      expect(
        await drafts.read('turn-1'),
        const AnswersDraft(turnId: 'turn-1', choices: choices),
      );
    },
  );

  test('карточка без ответа — баг экрана, запроса нет', () {
    expect(
      () => submit(const {'q5_1': AnswerChoice.unknown()}),
      throwsArgumentError,
    );
    verifyNever(
      () => turns.createTurn(
        caseId: any(named: 'caseId'),
        input: any(named: 'input'),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    );
  });

  group('ответы группы 2 (D66)', () {
    Future<List<QuestionAnswer>> sent(
      Map<String, AnswerChoice> selected,
    ) async {
      whenCreate().thenAnswer((_) async => 'turn-2');
      final asked = [for (final id in selected.keys) bank[id]!];
      await submit(selected, asked);

      final input =
          verify(
                () => turns.createTurn(
                  caseId: 'case-1',
                  input: captureAny(named: 'input'),
                  idempotencyKey: any(named: 'idempotencyKey'),
                ),
              ).captured.single
              as AnswersTurnInput;

      return input.answers;
    }

    test('поля — все ключи банка, пустое null, края обрезаны', () async {
      expect(
        await sent(const {
          'q5_7': AnswerChoice.fields({'name': '  ООО «Ромашка» '}),
        }),
        const [
          QuestionAnswer(
            questionId: 'q5_7',
            value: FieldsAnswerValue({
              'name': 'ООО «Ромашка»',
              'address': null,
            }),
          ),
        ],
      );
    });

    test('поля «Не знаю» — null целиком', () async {
      expect(await sent(const {'q5_7': AnswerChoice.unknown()}), const [
        QuestionAnswer(questionId: 'q5_7', value: NullAnswerValue()),
      ]);
    });

    test('раскрытие: «Да» с периодом, «Нет» и «Не знаю» — без', () async {
      expect(
        await sent(const {
          'q5_9': AnswerChoice.values(
            _yes,
            period: AnswerPeriodDraft(from: '2022', to: '2024'),
          ),
        }),
        const [
          QuestionAnswer(
            questionId: 'q5_9',
            value: FollowUpAnswerValue(
              status: 'yes',
              period: YearPeriod(fromYear: 2022, toYear: 2024),
            ),
          ),
        ],
      );
    });

    test('раскрытие «Не знаю» вариантом — status unknown', () async {
      expect(
        await sent(const {
          'q5_9': AnswerChoice.values({'unknown'}),
        }),
        const [
          QuestionAnswer(
            questionId: 'q5_9',
            value: FollowUpAnswerValue(status: 'unknown'),
          ),
        ],
      );
    });

    test('«Ничего из этого» — пустой массив', () async {
      expect(
        await sent(const {
          'q5_13': AnswerChoice.values({'none'}),
        }),
        const [
          QuestionAnswer(questionId: 'q5_13', value: StringListAnswerValue([])),
        ],
      );
    });

    test('«Да» без периода — period null (D67)', () async {
      expect(
        await sent(const {
          'q5_9': AnswerChoice.values({'yes'}),
        }),
        const [
          QuestionAnswer(
            questionId: 'q5_9',
            value: FollowUpAnswerValue(status: 'yes'),
          ),
        ],
      );
    });

    test('«По сегодня» — to_year null (D67)', () async {
      expect(
        await sent(const {
          'q5_9': AnswerChoice.values(
            _yes,
            period: AnswerPeriodDraft(from: '2022', toToday: true),
          ),
        }),
        const [
          QuestionAnswer(
            questionId: 'q5_9',
            value: FollowUpAnswerValue(
              status: 'yes',
              period: YearPeriod(fromYear: 2022),
            ),
          ),
        ],
      );
    });

    test('период не годами — ArgumentError, запроса нет', () {
      expect(
        () => submit(
          const {
            'q5_9': AnswerChoice.values(
              _yes,
              period: AnswerPeriodDraft(from: '2024', to: '2022'),
            ),
          },
          [bank['q5_9']!],
        ),
        throwsArgumentError,
      );
    });

    test('поля переживают черновик: при 409 на месте', () async {
      whenCreate().thenThrow(const TurnInProgressFailure(turnId: 'turn-3'));
      const selected = {
        'q5_7': AnswerChoice.fields({'name': 'ООО'}),
      };

      await submit(selected, [bank['q5_7']!]);

      final draft = await drafts.read('turn-1');
      expect(draft?.choices, selected);
    });
  });

  test('раскрытие, которое не показать, — «Не знаю» уходит null', () async {
    whenCreate().thenAnswer((_) async => 'turn-2');
    const unknownKind = Question(
      id: 'q5_9',
      block: 'debtor',
      text: 'Больничный?',
      type: QuestionType.single,
      options: [
        QuestionOption(value: 'yes', label: 'Да'),
        QuestionOption(value: 'unknown', label: 'Не знаю'),
      ],
      followUp: QuestionFollowUp(
        onValue: 'yes',
        kind: QuestionFollowUpKind.unknown,
      ),
      field: 'debtor_profile.sick_leave',
    );

    await submit(const {'q5_9': AnswerChoice.unknown()}, [unknownKind]);

    verify(
      () => turns.createTurn(
        caseId: 'case-1',
        input: const AnswersTurnInput([
          QuestionAnswer(questionId: 'q5_9', value: NullAnswerValue()),
        ]),
        idempotencyKey: 'key-1',
      ),
    ).called(1);
  });
}
