import 'package:case_data/data/data_source/turns_remote_data_source.dart';
import 'package:case_data/data/dto/create_turn_request.dart';
import 'package:case_data/data/dto/turn_accepted_response.dart';
import 'package:case_data/data/dto/turn_response.dart';
import 'package:case_data/data/turn_urls.dart';
import 'package:case_data/domain/entities/turn_stage.dart';
import 'package:case_data/domain/entities/turn_status.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';

class _MockRestClient extends Mock implements RestClientService {}

void main() {
  late _MockRestClient restClient;
  late TurnsRemoteDataSourceImpl dataSource;

  const caseId = '0aa00009-0000-4000-8000-000000000001';
  const turnId = '0aa00011-0000-4000-8000-000000000001';

  const turnJson = <String, dynamic>{
    'id': turnId,
    'case_id': caseId,
    'index': 1,
    'input': {'message': 'Пристав бездействует год'},
    'status': 'processing',
    'stage': 'analyzing',
    'created_at': '2026-09-19T10:00:00Z',
    'completed_at': null,
  };

  setUp(() {
    restClient = _MockRestClient();
    dataSource = TurnsRemoteDataSourceImpl(restClient: restClient);
  });

  When<Future<TurnAcceptedResponse>> whenPost() => when(
    () => restClient.post<TurnAcceptedResponse>(
      any(),
      body: any(named: 'body'),
      options: any(named: 'options'),
      parser: any(named: 'parser'),
    ),
  );

  test('POST на /cases/{id}/turns: message в теле, ключ в заголовке', () async {
    whenPost().thenAnswer((invocation) async {
      final parser =
          invocation.namedArguments[#parser]
              as DataParser<TurnAcceptedResponse>;

      return parser.parse(const {'turn_id': turnId, 'status': 'processing'});
    });

    final response = await dataSource.createTurn(
      caseId: caseId,
      request: const CreateTurnRequest(message: 'Пристав бездействует год'),
      idempotencyKey: 'key-1',
    );

    expect(response.turnId, turnId);
    final options =
        verify(
              () => restClient.post<TurnAcceptedResponse>(
                TurnUrls.turns(caseId),
                body: const {'message': 'Пристав бездействует год'},
                options: captureAny(named: 'options'),
                parser: any(named: 'parser'),
              ),
            ).captured.single
            as Options;
    expect(options.headers, {'Idempotency-Key': 'key-1'});
    expect(TurnUrls.turns(caseId), '/api/v1/cases/$caseId/turns');
  });

  test('ошибка сети пробрасывается как есть', () {
    whenPost().thenThrow(const NoConnectionFailure());

    expect(
      () => dataSource.createTurn(
        caseId: caseId,
        request: const CreateTurnRequest(message: 'текст'),
        idempotencyKey: 'key-1',
      ),
      throwsA(isA<NoConnectionFailure>()),
    );
  });

  test('GET хода идёт через getResponse — с заголовками ответа', () async {
    when(
      () => restClient.getResponse<TurnResponse>(
        any(),
        parser: any(named: 'parser'),
      ),
    ).thenAnswer((invocation) async {
      final parser =
          invocation.namedArguments[#parser] as DataParser<TurnResponse>;

      return RestResponse(
        data: parser.parse(turnJson),
        headers: const {
          'date': ['Sat, 19 Sep 2026 10:00:30 GMT'],
        },
      );
    });

    final response = await dataSource.getTurn(caseId: caseId, turnId: turnId);

    expect(response.data.id, turnId);
    expect(response.data.status, TurnStatus.processing);
    expect(response.data.stage, TurnStage.analyzing);
    expect(response.header('date'), 'Sat, 19 Sep 2026 10:00:30 GMT');
    verify(
      () => restClient.getResponse<TurnResponse>(
        TurnUrls.turn(caseId, turnId),
        parser: any(named: 'parser'),
      ),
    ).called(1);
    expect(
      TurnUrls.turn(caseId, turnId),
      '/api/v1/cases/$caseId/turns/$turnId',
    );
  });

  test('POST отмены — без тела и без ключа идемпотентности', () async {
    when(
      () => restClient.post<TurnResponse>(any(), parser: any(named: 'parser')),
    ).thenAnswer((invocation) async {
      final parser =
          invocation.namedArguments[#parser] as DataParser<TurnResponse>;

      return parser.parse({...turnJson, 'status': 'cancelled'});
    });

    final response = await dataSource.cancelTurn(
      caseId: caseId,
      turnId: turnId,
    );

    expect(response.status, TurnStatus.cancelled);
    verify(
      () => restClient.post<TurnResponse>(
        TurnUrls.cancel(caseId, turnId),
        parser: any(named: 'parser'),
      ),
    ).called(1);
    expect(
      TurnUrls.cancel(caseId, turnId),
      '/api/v1/cases/$caseId/turns/$turnId/cancel',
    );
  });
}
