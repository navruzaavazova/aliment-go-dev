import 'package:case_data/data/data_source/turns_remote_data_source.dart';
import 'package:case_data/data/dto/create_turn_request.dart';
import 'package:case_data/data/dto/turn_accepted_response.dart';
import 'package:case_data/data/turn_urls.dart';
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
}
