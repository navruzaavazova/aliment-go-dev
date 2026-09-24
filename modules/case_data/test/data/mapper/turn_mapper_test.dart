import 'package:case_data/data/dto/turn_response.dart';
import 'package:case_data/data/mapper/turn_mapper.dart';
import 'package:case_data/domain/entities/turn_input.dart';
import 'package:case_data/domain/entities/turn_result.dart';
import 'package:case_data/domain/entities/turn_status.dart';
import 'package:flutter_test/flutter_test.dart';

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

    test('ready — UnsupportedTurnResult до экрана плана', () {
      expect(
        response(
          status: TurnStatus.ready,
          result: const {'status': 'ready', 'plan': <String, dynamic>{}},
        ).toEntity().result,
        const UnsupportedTurnResult(),
      );
    });

    test('stop — UnsupportedTurnResult', () {
      expect(
        response(
          status: TurnStatus.stop,
          result: const {
            'status': 'stop',
            'reason_code': 'abroad',
            'message': 'К юристу',
          },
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

    final unsupported = <String, Map<String, dynamic>>{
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
  });
}
