import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:turn/data/dto/question_bank_response.dart';
import 'package:turn/data/mapper/question_bank_mapper.dart';
import 'package:turn/data/repository/answers_draft_repository_impl.dart';
import 'package:turn/domain/entities/answer_choice.dart';
import 'package:turn/domain/entities/question_bank.dart';
import 'package:turn/domain/entities/question_round_outcome.dart';
import 'package:turn/domain/entities/turn_target.dart';
import 'package:turn/domain/failures/questions_unavailable_failure.dart';
import 'package:turn/domain/repository_interfaces/question_bank_repository.dart';
import 'package:turn/domain/usecases/load_question_round_use_case.dart';

import '../../support/memory_storage.dart';
import '../../support/question_bank_fixture.dart';

class _MockTurnRepository extends Mock implements TurnRepository {}

class _MockBankRepository extends Mock implements QuestionBankRepository {}

void main() {
  late _MockTurnRepository turns;
  late _MockBankRepository banks;
  late AnswersDraftRepositoryImpl drafts;
  late MockLogger logger;
  late LoadQuestionRoundUseCase useCase;

  const target = TurnTarget(caseId: 'case-1', turnId: 'turn-1');
  final bank = QuestionBankResponse.fromJson(questionBankJson).toEntity();
  final emptyBank = QuestionBank(version: 'v0', questions: const []);

  setUp(() {
    turns = _MockTurnRepository();
    banks = _MockBankRepository();
    logger = MockLogger();
    drafts = AnswersDraftRepositoryImpl(
      localStorage: MemoryLocalStorage(),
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
}
