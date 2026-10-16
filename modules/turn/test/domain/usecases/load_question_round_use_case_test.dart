import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:reference/reference.dart';
import 'package:turn/data/repository/answers_draft_repository_impl.dart';
import 'package:turn/domain/entities/answer_choice.dart';
import 'package:turn/domain/entities/question_round_outcome.dart';
import 'package:turn/domain/entities/turn_target.dart';
import 'package:turn/domain/failures/questions_unavailable_failure.dart';
import 'package:turn/domain/usecases/load_question_round_use_case.dart';

import '../../support/memory_storage.dart';
import '../../support/questions_fixture.dart';

class _MockTurnRepository extends Mock implements TurnRepository {}

class _MockBankRepository extends Mock implements QuestionBankRepository {}

void main() {
  late _MockTurnRepository turns;
  late _MockBankRepository banks;
  late AnswersDraftRepositoryImpl drafts;
  late MemoryLocalStorage storage;
  late MockLogger logger;
  late LoadQuestionRoundUseCase useCase;

  const target = TurnTarget(caseId: 'case-1', turnId: 'turn-1');
  final bank = fixtureBank;
  final emptyBank = QuestionBank(version: 'v0', questions: const []);

  setUp(() {
    turns = _MockTurnRepository();
    banks = _MockBankRepository();
    logger = MockLogger();
    storage = MemoryLocalStorage();
    drafts = AnswersDraftRepositoryImpl(
      localStorage: storage,
      secureStorage: MemorySecureStorage(),
      logger: logger,
    );
    useCase = LoadQuestionRoundUseCase(
      turnRepository: turns,
      bankRepository: banks,
      draftRepository: drafts,
      logger: logger,
    );
  });

  void whenTurn({
    TurnStatus status = TurnStatus.needInfo,
    TurnResult? result,
  }) =>
      when(() => turns.getTurn(caseId: 'case-1', turnId: 'turn-1')).thenAnswer(
        (_) async => TurnSnapshot(
          turn: Turn(
            id: 'turn-1',
            caseId: 'case-1',
            status: status,
            input: const MessageTurnInput('Пристав бездействует'),
            createdAt: DateTime.utc(2026, 9, 19, 10),
            result: result,
          ),
          serverNow: DateTime.utc(2026, 9, 19, 10, 1),
        ),
      );

  NeedInfoTurnResult needInfo(List<String> ids) =>
      NeedInfoTurnResult(round: 2, questionIds: ids, reason: 'нужно понять');

  void whenBank(QuestionBank cached, {QuestionBank? fresh}) {
    when(banks.get).thenAnswer((_) async => cached);
    when(() => banks.get(refresh: true))
        .thenAnswer((_) async => fresh ?? cached);
  }

  Future<QuestionRoundOutcome?> load() async =>
      (await useCase(target))
          .fold(onSuccess: (value) => value, onFailure: (_) => null);

  test('need_info — вопросы в порядке модели, банк из кэша', () async {
    whenTurn(result: needInfo(['q7_2', 'q5_1']));
    whenBank(bank);

    final round = await load() as QuestionRound?;

    expect(round?.round, 2);
    expect(round?.questions.map((q) => q.id), ['q7_2', 'q5_1']);
    expect(round?.choices, isEmpty);
    verifyNever(() => banks.get(refresh: true));
  });

  test('id нет в кэше — банк перезапрошен, вопрос нашёлся', () async {
    whenTurn(result: needInfo(['q5_1', 'q9_1']));
    whenBank(
      QuestionBank(version: 'v0', questions: [bank['q5_1']!]),
      fresh: bank,
    );

    final round = await load() as QuestionRound?;

    expect(round?.questions.map((q) => q.id), ['q5_1', 'q9_1']);
    verify(() => banks.get(refresh: true)).called(1);
  });

  test('id нет и после перезапроса — вопрос пропущен, в лог', () async {
    whenTurn(result: needInfo(['q5_1', 'q99_1']));
    whenBank(bank);

    final round = await load() as QuestionRound?;

    expect(round?.questions.map((q) => q.id), ['q5_1']);
    verify(() => logger.warning('Вопросов раунда нет в банке v1: q99_1'))
        .called(1);
  });

  test('ни одного вопроса в банке — QuestionsUnavailableFailure', () async {
    whenTurn(result: needInfo(['q99_1']));
    whenBank(emptyBank);

    final result = await useCase(target);

    expect(
      result.fold(onSuccess: (_) => null, onFailure: (failure) => failure),
      const QuestionsUnavailableFailure(),
    );
  });

  test('ход отменён — QuestionRoundGone, банк не нужен', () async {
    whenTurn(status: TurnStatus.cancelled);

    expect(await load(), const QuestionRoundGone(TurnStatus.cancelled));
    verifyNever(banks.get);
  });

  test('план уже готов — QuestionRoundGone', () async {
    whenTurn(status: TurnStatus.ready, result: const UnsupportedTurnResult());

    expect(await load(), const QuestionRoundGone(TurnStatus.ready));
  });

  test('выбор из черновика — только то, что ещё можно показать', () async {
    whenTurn(result: needInfo(['q5_1', 'q7_2', 'q9_1']));
    whenBank(bank);
    await drafts.saveChoices('turn-1', const {
      'q5_1': AnswerChoice.values({'employed'}),
      // Варианта больше нет в банке.
      'q7_2': AnswerChoice.values({'no_search', 'gone'}),
      'q9_1': AnswerChoice.unknown(),
      // Вопрос не из этого раунда.
      'q1_1': AnswerChoice.unknown(),
    });

    final round = await load() as QuestionRound?;

    expect(round?.choices, const {
      'q5_1': AnswerChoice.values({'employed'}),
      'q9_1': AnswerChoice.unknown(),
    });
  });

  test('single с двумя вариантами в черновике — отброшен', () async {
    whenTurn(result: needInfo(['q5_1']));
    whenBank(bank);
    await drafts.saveChoices('turn-1', const {
      'q5_1': AnswerChoice.values({'employed', 'unemployed'}),
    });

    expect((await load() as QuestionRound?)?.choices, isEmpty);
  });

  test('нет сети — failure', () async {
    when(() => turns.getTurn(caseId: 'case-1', turnId: 'turn-1'))
        .thenThrow(const NoConnectionFailure());

    final result = await useCase(target);

    expect(
      result.fold(onSuccess: (_) => null, onFailure: (failure) => failure),
      isA<NoConnectionFailure>(),
    );
  });

  group('черновик группы 2 (D66)', () {
    const period = AnswerPeriodDraft(from: '2022', to: '2024');

    Future<Map<String, AnswerChoice>?> choicesFrom(
      Map<String, AnswerChoice> stored,
    ) async {
      whenTurn(result: needInfo(['q5_7', 'q5_9', 'q5_13']));
      whenBank(bank);
      await drafts.saveChoices('turn-1', stored);

      return (await load() as QuestionRound?)?.choices;
    }

    test('поля, период под «Да» и «Ничего из этого» — на месте', () async {
      const stored = {
        'q5_7': AnswerChoice.fields({'name': 'ООО «Ромашка»'}),
        'q5_9': AnswerChoice.values({'yes'}, period: period),
        'q5_13': AnswerChoice.values({'none'}),
      };

      expect(await choicesFrom(stored), stored);
    });

    test('чужая форма по вопросу — отброшена', () async {
      expect(
        await choicesFrom(const {
          // Поле не из банка.
          'q5_7': AnswerChoice.fields({'inn': '7700000000'}),
          // Период под «Нет».
          'q5_9': AnswerChoice.values({'no'}, period: period),
          // «Ничего из этого» вместе с вариантом.
          'q5_13': AnswerChoice.values({'none', 'driving_main_income'}),
        }),
        isEmpty,
      );
    });

    test(
      '«Не знаю» ссылкой у раскрытия — отброшено, у полей — на месте',
      () async {
        expect(
          await choicesFrom(const {
            'q5_7': AnswerChoice.unknown(),
            'q5_9': AnswerChoice.unknown(),
          }),
          const {'q5_7': AnswerChoice.unknown()},
        );
      },
    );

    test('черновик до D66 без period читается', () async {
      whenTurn(result: needInfo(['q5_1']));
      whenBank(bank);
      storage.values['turn_answers_draft'] =
          '{"turn_id":"turn-1","choices":{"q5_1":'
          '{"values":["employed"],"isUnknown":false}}}';

      expect((await load() as QuestionRound?)?.choices, const {
        'q5_1': AnswerChoice.values({'employed'}),
      });
    });
  });
}
