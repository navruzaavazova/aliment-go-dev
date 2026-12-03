import 'dart:convert';
import 'dart:io';

import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:reference/data/dto/question_bank_response.dart';
import 'package:reference/data/mapper/question_bank_mapper.dart';
import 'package:reference/reference.dart';
import 'package:turn/data/repository/answers_draft_repository_impl.dart';
import 'package:turn/domain/entities/answer_choice.dart';
import 'package:turn/domain/entities/answered_fact.dart';
import 'package:turn/domain/entities/question_round_outcome.dart';
import 'package:turn/domain/entities/questions_target.dart';
import 'package:turn/domain/entities/turn_target.dart';
import 'package:turn/domain/failures/questions_unavailable_failure.dart';
import 'package:turn/domain/services/block_question_rules.dart';
import 'package:turn/domain/usecases/load_question_round_use_case.dart';

import '../../support/block_fixture.dart';
import '../../support/memory_storage.dart';
import '../../support/questions_fixture.dart';

class _MockTurnRepository extends Mock implements TurnRepository {}

class _MockBankRepository extends Mock implements QuestionBankRepository {}

class _MockCaseRepository extends Mock implements CaseRepository {}

void main() {
  late _MockTurnRepository turns;
  late _MockBankRepository banks;
  late AnswersDraftRepositoryImpl drafts;
  late MemoryLocalStorage storage;
  late MockLogger logger;
  late LoadQuestionRoundUseCase useCase;
  late _MockCaseRepository cases;

  const target = RoundQuestionsTarget(
    TurnTarget(caseId: 'case-1', turnId: 'turn-1'),
  );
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
    cases = _MockCaseRepository();
    useCase = LoadQuestionRoundUseCase(
      turnRepository: turns,
      caseRepository: cases,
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

  void whenCaseFacts(Map<String, Object?> json) =>
      when(() => cases.getCase(caseId: 'case-1')).thenAnswer(
        (_) async => Case(
          id: 'case-1',
          title: 'Дело',
          status: CaseStatus.active,
          planStatus: PlanStatus.actual,
          createdAt: DateTime.utc(2026, 11),
          updatedAt: DateTime.utc(2026, 11),
          facts: const Facts(),
          rawFacts: RawFacts(json),
        ),
      );

  group('need_info с block_id (D74)', () {
    setUp(() => whenCaseFacts(const {}));

    test(
      'модель прислала зависимый, целевой в facts — в answeredInFacts',
      () async {
        whenTurn(
          result: const NeedInfoTurnResult(
            round: 1,
            questionIds: ['q4_2'],
            reason: 'блок',
            blockId: 'search',
          ),
        );
        whenBank(fixtureSearchBank);
        whenCaseFacts(const {
          'debtor_profile': {'wanted': 'no'},
        });

        final round = await load() as QuestionRound?;

        expect(round?.questions.map((q) => q.id), ['q4_2']);
        expect(round?.answeredInFacts.keys, ['q4_1']);
        expect(round?.answeredInFacts['q4_1']?.values, {'no'});
      },
    );

    test('дело не загрузилось — ошибка, а не раунд без facts', () async {
      whenTurn(
        result: const NeedInfoTurnResult(
          round: 1,
          questionIds: ['q4_2'],
          reason: 'блок',
          blockId: 'search',
        ),
      );
      whenBank(fixtureSearchBank);
      when(() => cases.getCase(caseId: 'case-1'))
          .thenThrow(const NoConnectionFailure());

      final result = await useCase(target);

      expect(
        result.fold(onSuccess: (_) => null, onFailure: (failure) => failure),
        isA<NoConnectionFailure>(),
      );
    });

    test('видимых вопросов нет — QuestionsUnavailableFailure', () async {
      // q4_2 — при «Нет» на q4_1, а в анкете «Да»: пустой S7 не рисуем.
      whenTurn(
        result: const NeedInfoTurnResult(
          round: 1,
          questionIds: ['q4_2'],
          reason: 'блок',
          blockId: 'search',
        ),
      );
      whenBank(fixtureSearchBank);
      whenCaseFacts(const {
        'debtor_profile': {'wanted': 'yes'},
      });

      final result = await useCase(target);

      expect(
        result.fold(onSuccess: (_) => null, onFailure: (failure) => failure),
        isA<QuestionsUnavailableFailure>(),
      );
      verify(() => logger.warning(any())).called(1);
    });

    group('банк v5: этап торгов по цепочке опросника (D89)', () {
      final v5 = QuestionBankResponse.fromJson(
        jsonDecode(File('../../question_bank/v5.json').readAsStringSync())
            as Map<String, dynamic>,
      ).toEntity();

      setUp(
        () => whenTurn(
          result: const NeedInfoTurnResult(
            round: 1,
            questionIds: ['q12_3'],
            reason: 'блок',
            blockId: 'arrest_sale',
          ),
        ),
      );

      test('до опросника — этап торгов задаётся', () async {
        whenBank(v5);

        final round = await load() as QuestionRound?;

        expect(round?.questions.map((q) => q.id), ['q12_3']);
      });

      test('«Арест — Нет» — этап торгов скрыт, раунд недоступен', () async {
        whenBank(v5);
        whenCaseFacts(const {
          'blocks': {
            'arrest_sale': {
              'arrest_imposed': {'status': 'no', 'date': null},
              'appraisal_done': null,
              'auction_transferred': null,
            },
          },
        });

        final result = await useCase(target);

        expect(
          result.fold(onSuccess: (_) => null, onFailure: (failure) => failure),
          isA<QuestionsUnavailableFailure>(),
        );
      });
    });

    test('раунд без block_id — дело не читается', () async {
      whenTurn(result: needInfo(['q5_1']));
      whenBank(bank);

      await load();

      verifyNever(() => cases.getCase(caseId: any(named: 'caseId')));
    });

    test('раунд блока — блок из банка для шапки', () async {
      whenTurn(
        result: const NeedInfoTurnResult(
          round: 1,
          questionIds: ['q4_1'],
          reason: 'блок',
          blockId: 'search',
        ),
      );
      whenBank(fixtureBlockBank);

      final round = await load() as QuestionRound?;

      expect(round?.blockId, 'search');
      expect(round?.block?.title, 'Розыск');
      verifyNever(() => banks.get(refresh: true));
    });

    test('блока нет в кэше — банк перезапрошен', () async {
      whenTurn(
        result: const NeedInfoTurnResult(
          round: 1,
          questionIds: ['q4_1'],
          reason: 'блок',
          blockId: 'search',
        ),
      );
      whenBank(
        QuestionBank(version: 'v1', questions: fixtureBlockBank.questions),
        fresh: fixtureBlockBank,
      );

      final round = await load() as QuestionRound?;

      expect(round?.blockId, 'search');
      verify(() => banks.get(refresh: true)).called(1);
    });
  });

  group('вопросы блока без хода (AG-0037, D74)', () {
    const search = BlockQuestionsTarget(caseId: 'case-1', blockId: 'search');

    void whenFacts(Map<String, Object?> json) =>
        when(() => cases.getCase(caseId: 'case-1')).thenAnswer(
          (_) async => Case(
            id: 'case-1',
            title: 'Дело',
            status: CaseStatus.active,
            planStatus: PlanStatus.actual,
            createdAt: DateTime.utc(2026, 11),
            updatedAt: DateTime.utc(2026, 11),
            facts: const Facts(),
            rawFacts: RawFacts(json),
          ),
        );

    Future<QuestionRoundOutcome?> loadBlock(QuestionsTarget target) async =>
        (await useCase(target))
            .fold(onSuccess: (value) => value, onFailure: (_) => null);

    test('ничего не отвечено — все вопросы блока, без плашки', () async {
      whenBank(fixtureSearchBank);
      whenFacts(const {});

      final round = await loadBlock(search) as QuestionRound?;

      expect(round?.questions.map((q) => q.id), ['q4_1', 'q4_2']);
      expect(round?.block?.title, 'Розыск');
      expect(round?.hasSkipped, isFalse);
      verifyNever(
        () => turns.getTurn(
          caseId: any(named: 'caseId'),
          turnId: any(named: 'turnId'),
        ),
      );
    });

    test('отвеченный в facts отброшен, show_if — по его значению', () async {
      whenBank(fixtureSearchBank);
      whenFacts(const {
        'debtor_profile': {'wanted': 'no'},
      });

      final round = await loadBlock(search) as QuestionRound?;

      expect(round?.questions.map((q) => q.id), ['q4_2']);
      expect(round?.answeredInFacts, {
        'q4_1': AnsweredFact(
          question: fixtureSearchBank['q4_1']!,
          values: {'no'},
        ),
      });
      expect(round?.hasSkipped, isTrue);
    });

    test(
      'wanted: unknown из S4.6 — не из вариантов q4_1, вопрос задаётся',
      () async {
        whenBank(fixtureSearchBank);
        whenFacts(const {
          'debtor_profile': {'wanted': 'unknown'},
        });

        final round = await loadBlock(search) as QuestionRound?;

        expect(round?.questions.map((q) => q.id), ['q4_1', 'q4_2']);
      },
    );

    test('всё отвечено или скрыто — BlockAllAnswered', () async {
      whenBank(fixtureSearchBank);

      // q4_1 «Да» — q4_2 по show_if не показывается.
      whenFacts(const {
        'debtor_profile': {'wanted': 'yes'},
      });
      expect(await loadBlock(search), const BlockAllAnswered('search'));

      whenFacts(const {
        'debtor_profile': {'wanted': 'no', 'hiding_signs': 'no'},
      });
      expect(await loadBlock(search), const BlockAllAnswered('search'));
    });

    test(
      'ход после ответа (AG-0039) — сразу ход: банк и дело не нужны',
      () async {
        const reply = BlockQuestionsTarget(
          caseId: 'case-1',
          blockId: 'koap_5_35_1',
          replyKey: 'req_koap_5_35_1:refusal:2026-11-01T00:00:00.000Z',
        );

        expect(await loadBlock(reply), const BlockAllAnswered('koap_5_35_1'));
        verifyNever(() => banks.get(refresh: any(named: 'refresh')));
        verifyNever(() => cases.getCase(caseId: any(named: 'caseId')));
      },
    );

    test('ход после ответа — свой черновик, ключ по отпечатку ответа', () {
      const reply = BlockQuestionsTarget(
        caseId: 'case-1',
        blockId: 'search',
        replyKey: 'doc:refusal:a',
      );
      const sameReply = BlockQuestionsTarget(
        caseId: 'case-1',
        blockId: 'search',
        replyKey: 'doc:refusal:a',
      );
      const fixedReply = BlockQuestionsTarget(
        caseId: 'case-1',
        blockId: 'search',
        replyKey: 'doc:formal_reply:a',
      );

      expect(reply.afterReply, isTrue);
      expect(search.afterReply, isFalse);
      expect(reply.draftKey, isNot(search.draftKey));
      // «Повторить» — тот же ключ идемпотентности, исправленный ответ — новый.
      expect(reply.draftKey, sameReply.draftKey);
      expect(reply.draftKey, isNot(fixedReply.draftKey));
    });

    test(
      '«Пройти заново» — все вопросы, ответы из facts, черновик поверх',
      () async {
        const restart = BlockQuestionsTarget(
          caseId: 'case-1',
          blockId: 'search',
          isRestart: true,
        );
        whenBank(fixtureSearchBank);
        whenFacts(const {
          'debtor_profile': {'wanted': 'no', 'hiding_signs': 'no'},
        });
        await drafts.saveChoices(restart.draftKey, const {
          'q4_2': AnswerChoice.values({'self_hiding'}),
        });

        final round = await loadBlock(restart) as QuestionRound?;

        expect(round?.questions.map((q) => q.id), ['q4_1', 'q4_2']);
        expect(round?.choices, const {
          'q4_1': AnswerChoice.values({'no'}),
          'q4_2': AnswerChoice.values({'self_hiding'}),
        });
        expect(round?.hasSkipped, isFalse);
      },
    );

    test(
      'блока нет и после перезапроса — QuestionsUnavailableFailure',
      () async {
        whenBank(bank);

        final result = await useCase(search);

        expect(
          result.fold(onSuccess: (_) => null, onFailure: (failure) => failure),
          isA<QuestionsUnavailableFailure>(),
        );
        verify(() => banks.get(refresh: true)).called(1);
      },
    );

    group('вопросы по ответу (on_reply, AG-0043)', () {
      const arrest = BlockQuestionsTarget(
        caseId: 'case-1',
        blockId: 'arrest_sale',
      );

      test('вход в блок — без on_reply, без плашки', () async {
        whenBank(fixtureArrestBank);
        whenFacts(const {});

        final round = await loadBlock(arrest) as QuestionRound?;

        expect(round?.questions.map((q) => q.id), ['q12_3']);
        expect(round?.hasSkipped, isFalse);
      });

      test('«Пройти заново» — без on_reply', () async {
        const restart = BlockQuestionsTarget(
          caseId: 'case-1',
          blockId: 'arrest_sale',
          isRestart: true,
        );
        whenBank(fixtureArrestBank);
        whenFacts(const {
          'blocks': {
            'arrest_sale': {
              'auction_stage': 'unknown',
              'appraisal_agreed': 'no',
            },
          },
        });

        final round = await loadBlock(restart) as QuestionRound?;

        expect(round?.questions.map((q) => q.id), ['q12_3']);
      });

      test('осталось только on_reply — BlockAllAnswered', () async {
        whenBank(fixtureArrestBank);
        whenFacts(const {
          'blocks': {
            'arrest_sale': {'auction_stage': 'unknown'},
          },
        });

        expect(await loadBlock(arrest), const BlockAllAnswered('arrest_sale'));
      });

      test('need_info блока с on_reply — вопросы показаны', () async {
        whenTurn(
          result: const NeedInfoTurnResult(
            round: 1,
            questionIds: ['q12_5', 'q12_6'],
            reason: 'пришла оценка',
            blockId: 'arrest_sale',
          ),
        );
        whenBank(fixtureArrestBank);
        whenFacts(const {
          'blocks': {
            'arrest_sale': {'auction_stage': 'unknown'},
          },
        });

        final round = await load() as QuestionRound?;

        expect(round?.questions.map((q) => q.id), ['q12_5', 'q12_6']);
        expect(round?.blockId, 'arrest_sale');
      });
    });

    group('шаг-отметка «по кнопке» (D89)', () {
      const ask = BlockQuestionsTarget.ask(
        caseId: 'case-1',
        blockId: 'arrest_sale',
        ask: ['q12_7'],
      );

      test(
        'вход в блок — без on_demand; q12_3 виден, его целевой on_demand',
        () async {
          whenBank(fixtureQuestionnaireBank);
          whenFacts(const {});

          final round = await loadBlock(
            const BlockQuestionsTarget(
              caseId: 'case-1',
              blockId: 'arrest_sale',
            ),
          ) as QuestionRound?;

          expect(round?.questions.map((q) => q.id), [
            'q12_1',
            'q12_3',
            'q12_4',
          ]);
          expect(round?.onDemand.keys, {'q12_7', 'q12_8', 'q12_5', 'q12_9'});
        },
      );

      test(
        'отметка — вопрос и зависимые, отвеченные заново из facts',
        () async {
          whenBank(fixtureQuestionnaireBank);
          whenFacts(const {
            'blocks': {
              'arrest_sale': {
                'property_kinds': 'car',
                'arrest_imposed': {'status': 'yes', 'date': '2026-10-15'},
                'appraisal_done': {'status': 'no', 'date': null},
              },
            },
          });

          final round = await loadBlock(ask) as QuestionRound?;

          expect(round?.questions.map((q) => q.id), [
            'q12_7',
            'q12_8',
            'q12_5',
            'q12_9',
            'q12_3',
            'q12_4',
          ]);
          expect(
            round?.choices['q12_7'],
            const AnswerChoice.values({'yes'}, date: '15.10.2026'),
          );
          expect(round?.choices['q12_8'], const AnswerChoice.values({'no'}));
          expect(round?.hasSkipped, isFalse);
          expect(round?.blockId, 'arrest_sale');
        },
      );

      List<String> visibleOf(QuestionRound? round) => [
        if (round != null)
          for (final question in BlockQuestionRules.visibleQuestions(
            round.questions,
            round.choices,
            answeredInFacts: round.answeredInFacts,
            onDemand: round.onDemand,
          ))
            question.id,
      ];

      test(
        'вход: «Торги — Нет» в facts — этап торгов скрыт, без плашки (ревью)',
        () async {
          whenBank(fixtureQuestionnaireBank);
          whenFacts(const {
            'blocks': {
              'arrest_sale': {
                'arrest_imposed': {'status': 'yes', 'date': '2026-10-15'},
                'appraisal_done': {'status': 'yes', 'date': '2026-11-02'},
                'auction_transferred': 'no',
              },
            },
          });

          final round = await loadBlock(
            const BlockQuestionsTarget(
              caseId: 'case-1',
              blockId: 'arrest_sale',
            ),
          ) as QuestionRound?;

          expect(visibleOf(round), ['q12_1']);
          expect(round?.hasSkipped, isFalse);
        },
      );

      test('«Пройти заново» после «Арест — Нет» — этап торгов скрыт', () async {
        whenBank(fixtureQuestionnaireBank);
        whenFacts(const {
          'blocks': {
            'arrest_sale': {
              'property_kinds': 'car',
              'arrest_imposed': {'status': 'no', 'date': null},
              'auction_stage': null,
            },
          },
        });

        final round = await loadBlock(
          const BlockQuestionsTarget(
            caseId: 'case-1',
            blockId: 'arrest_sale',
            isRestart: true,
          ),
        ) as QuestionRound?;

        expect(visibleOf(round), ['q12_1']);
      });

      test(
        'вход: всё, что видно, отвечено, этап торгов скрыт — BlockAllAnswered',
        () async {
          whenBank(fixtureQuestionnaireBank);
          whenFacts(const {
            'blocks': {
              'arrest_sale': {
                'property_kinds': 'car',
                'arrest_imposed': {'status': 'no', 'date': null},
              },
            },
          });

          expect(
            await loadBlock(
              const BlockQuestionsTarget(
                caseId: 'case-1',
                blockId: 'arrest_sale',
              ),
            ),
            const BlockAllAnswered('arrest_sale'),
          );
        },
      );

      group('банк v5, который отдаёт Mockoon', () {
        final v5 = QuestionBankResponse.fromJson(
          jsonDecode(File('../../question_bank/v5.json').readAsStringSync())
              as Map<String, dynamic>,
        ).toEntity();
        const entry = BlockQuestionsTarget(
          caseId: 'case-1',
          blockId: 'arrest_sale',
        );

        test(
          'вход до опросника — его вопросов нет, этап торгов виден',
          () async {
            whenBank(v5);
            whenFacts(const {});

            final round = await loadBlock(entry) as QuestionRound?;

            expect(round?.questions.any((q) => q.onDemand), isFalse);
            expect(visibleOf(round), ['q12_1', 'q12_2', 'q12_3']);
          },
        );

        test('вход после «Арест — Нет» — этап торгов скрыт', () async {
          whenBank(v5);
          whenFacts(const {
            'blocks': {
              'arrest_sale': {
                'arrest_imposed': {'status': 'no', 'date': null},
                'appraisal_done': null,
                'auction_transferred': null,
                'auction_stage': null,
                'keep_offer_received': null,
              },
            },
          });

          final round = await loadBlock(entry) as QuestionRound?;

          expect(visibleOf(round), ['q12_1', 'q12_2']);
        });

        test('отметка — шесть вопросов опросника по порядку', () async {
          whenBank(v5);
          whenFacts(const {});

          final round = await loadBlock(
            const BlockQuestionsTarget.ask(
              caseId: 'case-1',
              blockId: 'arrest_sale',
              ask: ['q12_7'],
            ),
          ) as QuestionRound?;

          expect(round?.questions.map((q) => q.id), [
            'q12_7',
            'q12_8',
            'q12_5',
            'q12_9',
            'q12_3',
            'q12_4',
          ]);
          expect(visibleOf(round), ['q12_7']);
        });
      });

      test('черновик отметки — поверх ответов из facts, свой ключ', () async {
        whenBank(fixtureQuestionnaireBank);
        whenFacts(const {
          'blocks': {
            'arrest_sale': {
              'arrest_imposed': {'status': 'yes', 'date': null},
            },
          },
        });
        await drafts.saveChoices(ask.draftKey, const {
          'q12_7': AnswerChoice.values({'no'}),
        });

        final round = await loadBlock(ask) as QuestionRound?;

        expect(round?.choices['q12_7'], const AnswerChoice.values({'no'}));
        expect(ask.draftKey, 'block-ask:case-1:arrest_sale:q12_7');
      });

      test('часть id отметки незнакома банку — банк перезапрошен, известные показаны', () async {
        whenBank(fixtureQuestionnaireBank);
        whenFacts(const {});

        final round = await loadBlock(
          const BlockQuestionsTarget.ask(
            caseId: 'case-1',
            blockId: 'arrest_sale',
            ask: ['q12_7', 'q12_99'],
          ),
        ) as QuestionRound?;

        expect(round?.questions.first.id, 'q12_7');
        expect(round?.questions.map((q) => q.id), isNot(contains('q12_99')));
        verify(() => banks.get(refresh: true)).called(1);
      });

      test('вопросов отметки нет и после перезапроса — недоступно', () async {
        whenBank(fixtureArrestBank);
        whenFacts(const {});

        final result = await useCase(ask);

        expect(
          result.fold(onSuccess: (_) => null, onFailure: (failure) => failure),
          isA<QuestionsUnavailableFailure>(),
        );
        verify(() => banks.get(refresh: true)).called(1);
      });
    });

    test('дела нет — failure наверх', () async {
      whenBank(fixtureSearchBank);
      when(() => cases.getCase(caseId: 'case-1'))
          .thenThrow(const CaseNotFoundFailure());

      final result = await useCase(search);

      expect(
        result.fold(onSuccess: (_) => null, onFailure: (failure) => failure),
        isA<CaseNotFoundFailure>(),
      );
    });
  });
}
