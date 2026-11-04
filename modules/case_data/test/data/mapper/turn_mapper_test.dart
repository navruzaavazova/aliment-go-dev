import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/data/dto/turn_response.dart';
import 'package:case_data/data/mapper/turn_mapper.dart';
import 'package:case_data/domain/entities/question_answer.dart';
import 'package:case_data/domain/entities/turn_failure_code.dart';
import 'package:case_data/domain/entities/turn_input.dart';
import 'package:case_data/domain/entities/turn_result.dart';
import 'package:case_data/domain/entities/turn_status.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockLogger extends Mock implements Logger {}

void main() {
  TurnResponse response({
    TurnStatus status = TurnStatus.needInfo,
    Map<String, dynamic> input = const {'message': 'Пристав бездействует'},
    Map<String, dynamic>? result,
  }) => TurnResponse(
    id: 'turn-1',
    caseId: 'case-1',
    status: status,
    input: input,
    createdAt: DateTime.utc(2026, 9, 19, 10),
    result: result,
  );

  const needInfo = {
    'status': 'need_info',
    'round': 2,
    'questions': ['q5_1', 'q7_2', 'q8_1'],
    'reason': 'нужно понять занятость должника',
  };

  final planJson = <String, dynamic>{
    'id': 'plan-1',
    'case_id': 'case-1',
    'turn_id': 'turn-1',
    'version': 1,
    'stale': false,
    'created_at': '2026-09-19T10:00:09Z',
    'missing_fields': <String, dynamic>{},
    'algorithm': 'base',
    'summary': 'Пристав бездействует.',
    'assumptions': <String>[],
    'warnings': <Object>[],
    'steps': [
      {
        'n': 1,
        'kind': 'wait',
        'phase': 'now',
        'title': 'Ждём ответа',
        'body': '…',
        'documents': <String>[],
        'condition': null,
        'deadline': {
          'kind': 'working_days',
          'value': 16,
          'from': 'delivery',
          'submission_template_id': 'req_ip_status_info',
        },
      },
    ],
    'documents': <Object>[],
  };

  group('result', () {
    test('need_info — раунд, вопросы в порядке модели и причина', () {
      expect(
        response(result: needInfo).toEntity().result,
        const NeedInfoTurnResult(
          round: 2,
          questionIds: ['q5_1', 'q7_2', 'q8_1'],
          reason: 'нужно понять занятость должника',
        ),
      );
    });

    test('processing без result — null', () {
      expect(response(status: TurnStatus.processing).toEntity().result, isNull);
    });

    test('ready — план разобран моделью ядра', () {
      final result = response(
        status: TurnStatus.ready,
        result: {'status': 'ready', 'plan': planJson},
      ).toEntity().result;

      expect(result, isA<ReadyTurnResult>());
      final plan = (result! as ReadyTurnResult).plan;
      expect(plan.algorithm, PlanAlgorithm.base);
      expect(plan.steps.single.phase, PlanPhase.now);
      expect(
        plan.steps.single.deadline?.submissionTemplateId,
        'req_ip_status_info',
      );
    });

    test('ready с битым планом — UnsupportedTurnResult', () {
      for (final plan in <Object?>[
        null,
        'plan',
        const <String, dynamic>{},
        {...planJson, 'steps': 'много'},
      ]) {
        expect(
          response(
            status: TurnStatus.ready,
            result: {'status': 'ready', 'plan': plan},
          ).toEntity().result,
          const UnsupportedTurnResult(),
          reason: '$plan',
        );
      }
    });

    test('stop — причина по reason_code, message не маппится', () {
      expect(
        response(
          status: TurnStatus.stop,
          result: const {
            'status': 'stop',
            'reason_code': 'appeal_cassation',
            'message': 'К юристу',
          },
        ).toEntity().result,
        const StopTurnResult(StopReason.appealCassation),
      );
    });

    test('stop с незнакомым reason_code — StopReason.unknown', () {
      expect(
        response(
          status: TurnStatus.stop,
          result: const {
            'status': 'stop',
            'reason_code': 'moon',
            'message': '',
          },
        ).toEntity().result,
        const StopTurnResult(StopReason.unknown),
      );
    });

    test('stop без reason_code — UnsupportedTurnResult', () {
      expect(
        response(
          status: TurnStatus.stop,
          result: const {'status': 'stop', 'message': ''},
        ).toEntity().result,
        const UnsupportedTurnResult(),
      );
    });

    test('незнакомый status — UnsupportedTurnResult', () {
      expect(
        response(result: const {'status': 'wait'}).toEntity().result,
        const UnsupportedTurnResult(),
      );
    });

    test('need_info без status в result — UnsupportedTurnResult', () {
      expect(
        response(result: Map.of(needInfo)..remove('status')).toEntity().result,
        const UnsupportedTurnResult(),
      );
    });

    for (final field in ['round', 'questions', 'reason']) {
      test('need_info без $field — UnsupportedTurnResult', () {
        expect(
          response(result: Map.of(needInfo)..remove(field)).toEntity().result,
          const UnsupportedTurnResult(),
        );
      });
    }

    test('need_info с block_id (D74) — вопросы блока', () {
      final result = response(result: {...needInfo, 'block_id': 'uk_157'})
          .toEntity()
          .result;

      expect(result, isA<NeedInfoTurnResult>());
      expect((result! as NeedInfoTurnResult).blockId, 'uk_157');
      expect(
        (response(result: needInfo).toEntity().result! as NeedInfoTurnResult)
            .blockId,
        isNull,
      );
    });

    test('need_info с block_id не строкой — UnsupportedTurnResult', () {
      expect(
        response(result: {...needInfo, 'block_id': 7}).toEntity().result,
        const UnsupportedTurnResult(),
      );
    });

    test('need_info с не-строкой среди вопросов — UnsupportedTurnResult', () {
      expect(
        response(
          result: {
            ...needInfo,
            'questions': ['q5_1', 7],
          },
        ).toEntity().result,
        const UnsupportedTurnResult(),
      );
    });
  });

  group('input', () {
    TurnInput inputOf(Map<String, dynamic> input) =>
        response(input: input).toEntity().input;

    test('message — MessageTurnInput', () {
      expect(
        inputOf(const {'message': 'Пристав бездействует'}),
        const MessageTurnInput('Пристав бездействует'),
      );
    });

    test('message: null — текст стёрт (D72), ErasedMessageTurnInput', () {
      expect(inputOf(const {'message': null}), const ErasedMessageTurnInput());
    });

    test('ответы группы 2 (D66) — повтор хода разбирает объекты', () {
      expect(
        inputOf(const {
          'answers': [
            {
              'question_id': 'q5_7',
              'value': {'name': 'ООО «Ромашка»', 'address': null},
            },
            {
              'question_id': 'q5_9',
              'value': {
                'status': 'yes',
                'period': {'from_year': 2022, 'to_year': 2024},
              },
            },
            {
              'question_id': 'q5_10',
              'value': {'status': 'no', 'period': null},
            },
            {
              'question_id': 'q5_11',
              'value': {
                'status': 'yes',
                'period': {'from_year': 2022, 'to_year': null},
              },
            },
          ],
        }),
        const AnswersTurnInput([
          QuestionAnswer(
            questionId: 'q5_7',
            value: FieldsAnswerValue({
              'name': 'ООО «Ромашка»',
              'address': null,
            }),
          ),
          QuestionAnswer(
            questionId: 'q5_9',
            value: FollowUpAnswerValue(
              status: 'yes',
              period: YearPeriod(fromYear: 2022, toYear: 2024),
            ),
          ),
          QuestionAnswer(
            questionId: 'q5_10',
            value: FollowUpAnswerValue(status: 'no'),
          ),
          // «По сегодня» — to_year null (D67).
          QuestionAnswer(
            questionId: 'q5_11',
            value: FollowUpAnswerValue(
              status: 'yes',
              period: YearPeriod(fromYear: 2022),
            ),
          ),
        ]),
      );
    });

    test('ход блока (D74) — формы раскрытий и MultiFollowUpAnswer', () {
      expect(
        inputOf(const {
          'block_id': 'koap_5_35_1',
          'answers': [
            {
              'question_id': 'q15_2',
              'value': {'status': 'yes', 'date': '2026-03-14'},
            },
            {
              'question_id': 'q14_2',
              'value': {
                'status': 'yes',
                'period': {'from_month': '2025-01', 'to_month': null},
              },
            },
            {
              'question_id': 'q13_2',
              'value': {
                'values': ['arithmetic', 'other'],
                'text': 'Не учли платёж',
              },
            },
            {
              'question_id': 'q15_9',
              'value': {'status': 'no', 'text': null},
            },
            {
              'question_id': 'q15_3',
              'value': {'status': 'no', 'date': null},
            },
          ],
        }),
        BlockTurnInput(
          blockId: 'koap_5_35_1',
          answers: [
            QuestionAnswer(
              questionId: 'q15_2',
              value: DateFollowUpAnswerValue(
                status: 'yes',
                date: DateTime(2026, 3, 14),
              ),
            ),
            const QuestionAnswer(
              questionId: 'q14_2',
              value: MonthFollowUpAnswerValue(
                status: 'yes',
                period: MonthPeriod(fromMonth: YearMonth(2025, 1)),
              ),
            ),
            const QuestionAnswer(
              questionId: 'q13_2',
              value: MultiFollowUpAnswerValue(
                values: ['arithmetic', 'other'],
                text: 'Не учли платёж',
              ),
            ),
            const QuestionAnswer(
              questionId: 'q15_9',
              value: TextFollowUpAnswerValue(status: 'no'),
            ),
            const QuestionAnswer(
              questionId: 'q15_3',
              value: DateFollowUpAnswerValue(status: 'no'),
            ),
          ],
        ),
      );
    });

    test('ход блока без ответов — BlockTurnInput с пустым списком', () {
      expect(
        inputOf(const {'block_id': 'search', 'answers': <Object>[]}),
        const BlockTurnInput(blockId: 'search', answers: []),
      );
    });

    final unsupported = <String, Map<String, dynamic>>{
      'ход блока с ответом не по схеме': const {
        'block_id': 'search',
        'answers': [
          {'question_id': 'q4_1', 'value': 1},
        ],
      },
      'дата раскрытия не дата': const {
        'answers': [
          {
            'question_id': 'q15_2',
            'value': {'status': 'yes', 'date': 'вчера'},
          },
        ],
      },
      'месяц раскрытия не ГГГГ-ММ': const {
        'answers': [
          {
            'question_id': 'q14_2',
            'value': {
              'status': 'yes',
              'period': {'from_month': '2025-13', 'to_month': null},
            },
          },
        ],
      },
      'раскрытие с двумя ключами формы': const {
        'answers': [
          {
            'question_id': 'q15_2',
            'value': {'status': 'yes', 'date': null, 'text': null},
          },
        ],
      },
      'ни message, ни answers': const {},
      'пустой answers': const {'answers': <Object>[]},
      'ответ-число': const {
        'answers': [
          {'question_id': 'q9_1', 'value': 150000},
        ],
      },
      'ответ-период': const {
        'answers': [
          {
            'question_id': 'q9_2',
            'value': {'from': '2026-01-01'},
          },
        ],
      },
      'объект с не-строкой': const {
        'answers': [
          {
            'question_id': 'q5_7',
            'value': {'name': 1},
          },
        ],
      },
      'объект с ключом другой формы': const {
        'answers': [
          {
            'question_id': 'q5_7',
            'value': {'name': 'ООО', 'to': null},
          },
        ],
      },
      'пустой объект': const {
        'answers': [
          {'question_id': 'q5_7', 'value': <String, Object?>{}},
        ],
      },
      'раскрытие с периодом не годами': const {
        'answers': [
          {
            'question_id': 'q5_9',
            'value': {
              'status': 'yes',
              'period': {'from': '2022-01-01'},
            },
          },
        ],
      },
      'список не из строк': const {
        'answers': [
          {
            'question_id': 'q7_2',
            'value': ['no_search', 1],
          },
        ],
      },
      'ответ без value': const {
        'answers': [
          {'question_id': 'q5_1'},
        ],
      },
      'ответ без question_id': const {
        'answers': [
          {'value': 'unknown'},
        ],
      },
      'ответ не объект': const {
        'answers': ['q5_1'],
      },
    };

    for (final MapEntry(key: name, value: input) in unsupported.entries) {
      test('$name — UnsupportedTurnInput', () {
        expect(inputOf(input), const UnsupportedTurnInput());
      });
    }
  });

  test('fromJson — failure.code timeout (D72)', () {
    final turn = TurnResponse.fromJson(const {
      'id': 'turn-1',
      'case_id': 'case-1',
      'index': 1,
      'input': {'message': null},
      'status': 'failed',
      'failure': {'code': 'timeout'},
      'created_at': '2026-09-19T10:00:00Z',
    }).toEntity();

    expect(turn.failureCode, TurnFailureCode.timeout);
    expect(turn.input, const ErasedMessageTurnInput());
  });

  test('fromJson — result доходит до сущности', () {
    final turn = TurnResponse.fromJson(const {
      'id': 'turn-1',
      'case_id': 'case-1',
      'index': 1,
      'input': {'message': 'Пристав бездействует'},
      'status': 'need_info',
      'result': needInfo,
      'created_at': '2026-09-19T10:00:00Z',
      'completed_at': '2026-09-19T10:00:09Z',
    }).toEntity();

    expect(turn.result, isA<NeedInfoTurnResult>());
    expect(turn.completedAt, DateTime.utc(2026, 9, 19, 10, 0, 9));
  });

  test('completed_at у идущего хода — null', () {
    expect(
      response(status: TurnStatus.processing).toEntity().completedAt,
      isNull,
    );
  });

  group('лог битого итога', () {
    test('битый план — warning с ошибкой разбора и итог хода', () {
      final logger = _MockLogger();

      final turn = response(
        status: TurnStatus.ready,
        result: {
          'status': 'ready',
          'plan': {...planJson, 'steps': 'много'},
        },
      ).toEntity(logger: logger);

      expect(turn.result, const UnsupportedTurnResult());
      verify(
        () => logger.warning(
          'План хода turn-1 не по схеме',
          error: any(named: 'error'),
          stackTrace: any(named: 'stackTrace'),
        ),
      ).called(1);
      verify(
        () => logger.warning(any(that: contains('turn-1 (ready) не разобран'))),
      ).called(1);
    });

    test('разобранный итог — без лога', () {
      final logger = _MockLogger();

      response(result: needInfo).toEntity(logger: logger);

      verifyZeroInteractions(logger);
    });
  });
}
