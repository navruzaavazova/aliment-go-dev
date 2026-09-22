import 'package:case_data/data/data_source/turns_remote_data_source.dart';
import 'package:case_data/data/dto/create_turn_request.dart';
import 'package:case_data/data/dto/turn_accepted_response.dart';
import 'package:case_data/data/repository/turn_repository_impl.dart';
import 'package:case_data/domain/failures/turn_in_progress_failure.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';

class _MockRemoteDataSource extends Mock implements TurnsRemoteDataSource {}

void main() {
  late _MockRemoteDataSource remote;
  late TurnRepositoryImpl repository;

  const caseId = 'case-1';
  const runningTurnId = '0aa00011-0000-4000-8000-000000000002';

  setUpAll(() => registerFallbackValue(const CreateTurnRequest(message: '')));

  setUp(() {
    remote = _MockRemoteDataSource();
    repository = TurnRepositoryImpl(remoteDataSource: remote);
  });

  When<Future<TurnAcceptedResponse>> whenCreate() => when(
    () => remote.createTurn(
      caseId: any(named: 'caseId'),
      request: any(named: 'request'),
      idempotencyKey: any(named: 'idempotencyKey'),
    ),
  );

  Future<String> create() => repository.createTurn(
    caseId: caseId,
    message: 'Пристав бездействует',
    idempotencyKey: 'key-1',
  );

  ServerFailure<ServerError> conflict({
    String? code,
    Map<String, dynamic> details = const {},
  }) => ServerFailure<ServerError>(
    statusCode: 409,
    model: ServerError(message: 'Conflict', code: code, details: details),
  );

  test('202 — turn_id, message и ключ ушли как есть', () async {
    whenCreate().thenAnswer(
      (_) async => const TurnAcceptedResponse(turnId: 'turn-1'),
    );

    expect(await create(), 'turn-1');
    final request =
        verify(
              () => remote.createTurn(
                caseId: caseId,
                request: captureAny(named: 'request'),
                idempotencyKey: 'key-1',
              ),
            ).captured.single
            as CreateTurnRequest;
    expect(request.message, 'Пристав бездействует');
  });

  test('409 turn_in_progress — TurnInProgressFailure с turn_id', () {
    whenCreate().thenThrow(
      conflict(
        code: 'turn_in_progress',
        details: const {'code': 'turn_in_progress', 'turn_id': runningTurnId},
      ),
    );

    expect(create, throwsA(const TurnInProgressFailure(turnId: runningTurnId)));
  });

  test('409 без кода — ServerFailure как есть', () {
    final failure = conflict();
    whenCreate().thenThrow(failure);

    expect(create, throwsA(failure));
  });

  test('409 turn_in_progress без turn_id — ServerFailure как есть', () {
    final failure = conflict(
      code: 'turn_in_progress',
      details: const {'code': 'turn_in_progress'},
    );
    whenCreate().thenThrow(failure);

    expect(create, throwsA(failure));
  });

  test('нет сети — пробрасывается', () {
    whenCreate().thenThrow(const NoConnectionFailure());

    expect(create, throwsA(isA<NoConnectionFailure>()));
  });
}
