import 'dart:convert';

import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/data/data_source/turns_remote_data_source.dart';
import 'package:case_data/data/dto/create_turn_request.dart';
import 'package:case_data/data/dto/turn_accepted_response.dart';
import 'package:case_data/data/dto/turn_response.dart';
import 'package:case_data/data/repository/turn_repository_impl.dart';
import 'package:case_data/domain/entities/question_answer.dart';
import 'package:case_data/domain/entities/turn_failure_code.dart';
import 'package:case_data/domain/entities/turn_input.dart';
import 'package:case_data/domain/entities/turn_snapshot.dart';
import 'package:case_data/domain/entities/turn_stage.dart';
import 'package:case_data/domain/entities/turn_status.dart';
import 'package:case_data/domain/failures/case_archived_failure.dart';
import 'package:case_data/domain/failures/turn_in_progress_failure.dart';
import 'package:case_data/domain/failures/turn_not_cancellable_failure.dart';
import 'package:case_data/domain/failures/turn_not_found_failure.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';

class _MockRemoteDataSource extends Mock implements TurnsRemoteDataSource {}

class _RecordingLogger implements Logger {
  final List<String> warnings = [];

  @override
  void debug(String message) {}

  @override
  void info(String message) {}

  @override
  void warning(String message, {Object? error, StackTrace? stackTrace}) =>
      warnings.add(message);

  @override
  void error(Object error, StackTrace stackTrace, {String? message}) {}
}

void main() {
  late _MockRemoteDataSource remote;
  late _RecordingLogger logger;
  late TurnRepositoryImpl repository;

  const caseId = 'case-1';
  const turnId = '0aa00011-0000-4000-8000-000000000001';
  const runningTurnId = '0aa00011-0000-4000-8000-000000000002';

  final createdAt = DateTime.utc(2026, 9, 19, 10);
  const dateHeader = 'Sat, 19 Sep 2026 10:00:30 GMT';

  setUpAll(() => registerFallbackValue(const CreateTurnRequest.message('')));

  setUp(() {
    remote = _MockRemoteDataSource();
    logger = _RecordingLogger();
    repository = TurnRepositoryImpl(remoteDataSource: remote, logger: logger);
  });

  When<Future<TurnAcceptedResponse>> whenCreate() => when(
    () => remote.createTurn(
      caseId: any(named: 'caseId'),
      request: any(named: 'request'),
      idempotencyKey: any(named: 'idempotencyKey'),
    ),
  );

  When<Future<RestResponse<TurnResponse>>> whenGet() => when(
    () => remote.getTurn(
      caseId: any(named: 'caseId'),
      turnId: any(named: 'turnId'),
    ),
  );

  When<Future<TurnResponse>> whenCancel() => when(
    () => remote.cancelTurn(
      caseId: any(named: 'caseId'),
      turnId: any(named: 'turnId'),
    ),
  );

  Future<String> create({
    TurnInput input = const MessageTurnInput('Пристав бездействует'),
  }) => repository.createTurn(
    caseId: caseId,
    input: input,
    idempotencyKey: 'key-1',
  );

  TurnResponse turnResponse({
    TurnStatus status = TurnStatus.processing,
    TurnStage? stage = TurnStage.analyzing,
    TurnFailureResponse? failure,
    Map<String, dynamic> input = const {'message': 'Пристав бездействует'},
  }) => TurnResponse(
    id: turnId,
    caseId: caseId,
    status: status,
    input: input,
    createdAt: createdAt,
    stage: stage,
    failure: failure,
  );

  RestResponse<TurnResponse> restResponse(
    TurnResponse turn, {
    String? date = dateHeader,
  }) => RestResponse(
    data: turn,
    headers: {
      if (date != null) 'date': [date],
    },
  );

  ServerFailure<ServerError> serverFailure({
    required int statusCode,
    String? code,
    String message = 'Conflict',
    Map<String, dynamic> details = const {},
  }) => ServerFailure<ServerError>(
    statusCode: statusCode,
    model: ServerError(message: message, code: code, details: details),
  );

  group('createTurn', () {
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
      expect(request.toJson(), {'message': 'Пристав бездействует'});
    });

    test(
      'ответы — answers в теле, «Не знаю» без unknown уходит null',
      () async {
        whenCreate().thenAnswer(
          (_) async => const TurnAcceptedResponse(turnId: 'turn-1'),
        );

        await create(
          input: const AnswersTurnInput([
            QuestionAnswer(
              questionId: 'q5_1',
              value: StringAnswerValue('unknown'),
            ),
            QuestionAnswer(
              questionId: 'q7_2',
              value: StringListAnswerValue(['no_search', 'no_arrest']),
            ),
            QuestionAnswer(questionId: 'q8_1', value: NullAnswerValue()),
          ]),
        );

        final request =
            verify(
                  () => remote.createTurn(
                    caseId: caseId,
                    request: captureAny(named: 'request'),
                    idempotencyKey: 'key-1',
                  ),
                ).captured.single
                as CreateTurnRequest;
        expect(request.toJson(), {
          'answers': [
            {'question_id': 'q5_1', 'value': 'unknown'},
            {
              'question_id': 'q7_2',
              'value': ['no_search', 'no_arrest'],
            },
            {'question_id': 'q8_1', 'value': null},
          ],
        });
      },
    );

    test('ответы группы 2 (D66) — объект fields и FollowUpAnswer', () async {
      whenCreate().thenAnswer(
        (_) async => const TurnAcceptedResponse(turnId: 'turn-1'),
      );

      await create(
        input: const AnswersTurnInput([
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
            value: FollowUpAnswerValue(status: 'unknown'),
          ),
          QuestionAnswer(questionId: 'q5_13', value: StringListAnswerValue([])),
        ]),
      );

      final request =
          verify(
                () => remote.createTurn(
                  caseId: caseId,
                  request: captureAny(named: 'request'),
                  idempotencyKey: 'key-1',
                ),
              ).captured.single
              as CreateTurnRequest;
      expect(jsonDecode(jsonEncode(request.toJson())), {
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
            'value': {'status': 'unknown', 'period': null},
          },
          {'question_id': 'q5_13', 'value': <String>[]},
        ],
      });
    });

    test(
      'UnsupportedTurnInput и стёртый текст — ArgumentError, запроса нет',
      () {
        expect(
          () => create(input: const UnsupportedTurnInput()),
          throwsArgumentError,
        );
        expect(
          () => create(input: const ErasedMessageTurnInput()),
          throwsArgumentError,
        );
        verifyNever(
          () => remote.createTurn(
            caseId: any(named: 'caseId'),
            request: any(named: 'request'),
            idempotencyKey: any(named: 'idempotencyKey'),
          ),
        );
      },
    );

    test('409 turn_in_progress — TurnInProgressFailure с turn_id', () {
      whenCreate().thenThrow(
        serverFailure(
          statusCode: 409,
          code: 'turn_in_progress',
          details: const {'code': 'turn_in_progress', 'turn_id': runningTurnId},
        ),
      );

      expect(
        create,
        throwsA(const TurnInProgressFailure(turnId: runningTurnId)),
      );
    });

    test('409 case_archived — CaseArchivedFailure (AG-0031)', () {
      whenCreate().thenThrow(
        serverFailure(
          statusCode: 409,
          code: 'case_archived',
          details: const {'code': 'case_archived'},
        ),
      );

      expect(create, throwsA(isA<CaseArchivedFailure>()));
    });

    test('409 без кода — ServerFailure как есть', () {
      final failure = serverFailure(statusCode: 409);
      whenCreate().thenThrow(failure);

      expect(create, throwsA(failure));
    });

    test('409 turn_in_progress без turn_id — ServerFailure как есть', () {
      final failure = serverFailure(
        statusCode: 409,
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
  });

  group('getTurn', () {
    Future<TurnSnapshot> getTurn() =>
        repository.getTurn(caseId: caseId, turnId: turnId);

    test('200 — ход и серверное время из Date', () async {
      whenGet().thenAnswer((_) async => restResponse(turnResponse()));

      final snapshot = await getTurn();

      expect(snapshot.turn.id, turnId);
      expect(snapshot.turn.status, TurnStatus.processing);
      expect(snapshot.turn.stage, TurnStage.analyzing);
      expect(
        snapshot.turn.input,
        const MessageTurnInput('Пристав бездействует'),
      );
      expect(snapshot.turn.createdAt, createdAt);
      expect(snapshot.serverNow, DateTime.utc(2026, 9, 19, 10, 0, 30));
      expect(snapshot.elapsed, const Duration(seconds: 30));
      expect(logger.warnings, isEmpty);
    });

    test('failed — код причины в домене', () async {
      whenGet().thenAnswer(
        (_) async => restResponse(
          turnResponse(
            status: TurnStatus.failed,
            stage: null,
            failure: const TurnFailureResponse(
              code: TurnFailureCode.validationFailed,
            ),
          ),
        ),
      );

      final snapshot = await getTurn();

      expect(snapshot.turn.failureCode, TurnFailureCode.validationFailed);
      expect(snapshot.turn.stage, isNull);
      expect(snapshot.turn.isProcessing, isFalse);
    });

    test('ход с answers — AnswersTurnInput, его можно повторить', () async {
      whenGet().thenAnswer(
        (_) async => restResponse(
          turnResponse(
            input: const {
              'answers': [
                {'question_id': 'q5_1', 'value': 'unemployed'},
                {
                  'question_id': 'q7_2',
                  'value': ['no_search'],
                },
                {'question_id': 'q8_1', 'value': null},
              ],
            },
          ),
        ),
      );

      final snapshot = await getTurn();

      expect(
        snapshot.turn.input,
        const AnswersTurnInput([
          QuestionAnswer(
            questionId: 'q5_1',
            value: StringAnswerValue('unemployed'),
          ),
          QuestionAnswer(
            questionId: 'q7_2',
            value: StringListAnswerValue(['no_search']),
          ),
          QuestionAnswer(questionId: 'q8_1', value: NullAnswerValue()),
        ]),
      );
    });

    test('нет заголовка Date — часы устройства и warning', () async {
      final before = DateTime.now().toUtc();
      whenGet().thenAnswer(
        (_) async => restResponse(turnResponse(), date: null),
      );

      final snapshot = await getTurn();

      expect(
        snapshot.serverNow.isBefore(before),
        isFalse,
        reason: 'время устройства, а не эпоха',
      );
      expect(logger.warnings, hasLength(1));
    });

    test('битый заголовок Date — часы устройства и warning', () async {
      whenGet().thenAnswer(
        (_) async => restResponse(turnResponse(), date: 'позавчера'),
      );

      final snapshot = await getTurn();

      expect(snapshot.serverNow, isNotNull);
      expect(logger.warnings, hasLength(1));
    });

    test('404 — TurnNotFoundFailure', () {
      whenGet().thenThrow(
        serverFailure(
          statusCode: 404,
          code: 'turn_not_found',
          message: 'Turn not found',
        ),
      );

      expect(
        () => repository.getTurn(caseId: caseId, turnId: turnId),
        throwsA(isA<TurnNotFoundFailure>()),
      );
    });

    test('404 case_not_found — та же ошибка', () {
      whenGet().thenThrow(
        serverFailure(
          statusCode: 404,
          code: 'case_not_found',
          message: 'Case not found',
        ),
      );

      expect(
        () => repository.getTurn(caseId: caseId, turnId: turnId),
        throwsA(isA<TurnNotFoundFailure>()),
      );
    });

    test('нет сети — пробрасывается', () {
      whenGet().thenThrow(const NoConnectionFailure());

      expect(
        () => repository.getTurn(caseId: caseId, turnId: turnId),
        throwsA(isA<NoConnectionFailure>()),
      );
    });
  });

  group('cancelTurn', () {
    test('200 — отменённый ход', () async {
      whenCancel().thenAnswer(
        (_) async => turnResponse(status: TurnStatus.cancelled, stage: null),
      );

      final turn = await repository.cancelTurn(caseId: caseId, turnId: turnId);

      expect(turn.status, TurnStatus.cancelled);
    });

    test('409 turn_not_cancellable — статус из details', () {
      whenCancel().thenThrow(
        serverFailure(
          statusCode: 409,
          code: 'turn_not_cancellable',
          details: const {'code': 'turn_not_cancellable', 'status': 'ready'},
        ),
      );

      expect(
        () => repository.cancelTurn(caseId: caseId, turnId: turnId),
        throwsA(const TurnNotCancellableFailure(status: TurnStatus.ready)),
      );
    });

    test('409 turn_not_cancellable без статуса — unknown', () {
      whenCancel().thenThrow(
        serverFailure(
          statusCode: 409,
          code: 'turn_not_cancellable',
          details: const {'code': 'turn_not_cancellable'},
        ),
      );

      expect(
        () => repository.cancelTurn(caseId: caseId, turnId: turnId),
        throwsA(const TurnNotCancellableFailure(status: TurnStatus.unknown)),
      );
    });

    test('409 с другим кодом — ServerFailure как есть', () {
      final failure = serverFailure(statusCode: 409, code: 'case_archived');
      whenCancel().thenThrow(failure);

      expect(
        () => repository.cancelTurn(caseId: caseId, turnId: turnId),
        throwsA(failure),
      );
    });

    test('404 — TurnNotFoundFailure', () {
      whenCancel().thenThrow(
        serverFailure(statusCode: 404, code: 'turn_not_found'),
      );

      expect(
        () => repository.cancelTurn(caseId: caseId, turnId: turnId),
        throwsA(isA<TurnNotFoundFailure>()),
      );
    });
  });
}
