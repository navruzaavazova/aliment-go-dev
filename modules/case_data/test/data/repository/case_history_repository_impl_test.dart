import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/data/data_source/history_remote_data_source.dart';
import 'package:case_data/data/dto/case_event_page_response.dart';
import 'package:case_data/data/dto/documents_prepared_request.dart';
import 'package:case_data/data/repository/case_history_repository_impl.dart';
import 'package:case_data/domain/entities/case_history_item.dart';
import 'package:case_data/domain/entities/clarification.dart';
import 'package:case_data/domain/entities/prepared_documents_action.dart';
import 'package:case_data/domain/entities/question_answer.dart';
import 'package:case_data/domain/entities/turn_digest.dart';
import 'package:case_data/domain/entities/turn_failure_code.dart';
import 'package:case_data/domain/entities/turn_status.dart';
import 'package:case_data/domain/failures/case_not_found_failure.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';

class _MockRemoteDataSource extends Mock implements HistoryRemoteDataSource {}

class _FakeRequest extends Fake implements DocumentsPreparedRequest {}

class _RecordingLogger implements Logger {
  final List<String> messages = [];

  @override
  void debug(String message) {}

  @override
  void info(String message) => messages.add(message);

  @override
  void warning(String message, {Object? error, StackTrace? stackTrace}) =>
      messages.add(message);

  @override
  void error(Object error, StackTrace stackTrace, {String? message}) {}
}

void main() {
  setUpAll(() => registerFallbackValue(_FakeRequest()));

  late _MockRemoteDataSource remote;
  late _RecordingLogger logger;
  late CaseHistoryRepositoryImpl repository;

  const caseId = 'case-1';
  const gist = 'Удержания прекратились, долг вырос';

  Map<String, dynamic> digest({
    String status = 'ready',
    Object? failure,
    String? gist,
    List<Object> clarifications = const [],
  }) => {
    'turn_id': 'turn-2',
    'case_id': caseId,
    'index': 2,
    'status': status,
    'failure': ?failure,
    'gist': gist,
    'first': false,
    'clarifications_count': clarifications.length,
    'plan_version': status == 'ready' ? 2 : null,
    'resumable': false,
    'created_at': '2026-10-14T10:00:00Z',
    'clarifications': clarifications,
  };

  setUp(() {
    remote = _MockRemoteDataSource();
    logger = _RecordingLogger();
    repository = CaseHistoryRepositoryImpl(
      remoteDataSource: remote,
      logger: logger,
    );
  });

  void stubPage(List<Object?> items, {String? nextCursor}) =>
      when(
        () => remote.getEvents(
          caseId: any(named: 'caseId'),
          cursor: any(named: 'cursor'),
        ),
      ).thenAnswer(
        (_) async => CaseEventPageResponse.fromJson({
          'items': items,
          'next_cursor': nextCursor,
        }),
      );

  group('события по видам (D72)', () {
    test('все пять видов разбираются, курсор — дальше', () async {
      final items = <Map<String, dynamic>>[
        {
          'id': 'ev-response',
          'kind': 'response',
          'at': '2026-10-28T10:00:00Z',
          'response': {
            'submission_id': 'sub-5',
            'template_id': 'pet_arrest_accounts_property',
            'response': 'refusal',
            'appeal_due_at': '2026-11-07',
          },
        },
        {
          'id': 'ev-plan',
          'kind': 'plan_version',
          'at': '2026-10-14T10:01:00Z',
          'plan_version': {
            'version': 2,
            'turn_id': 'turn-2',
            'steps_count': 4,
            'documents_count': 4,
            'is_current': true,
          },
        },
        {
          'id': 'ev-turn',
          'kind': 'turn',
          'at': '2026-10-14T10:00:00Z',
          'turn': digest(
            gist: gist,
            clarifications: [
              {'question_id': 'q5_1', 'answer': null, 'assumed': true},
              {'question_id': 'q5_6', 'answer': 'yes', 'assumed': false},
              {
                'question_id': 'q7_2',
                'answer': ['no_response'],
                'assumed': false,
              },
            ],
          ),
        },
        {
          'id': 'ev-submission',
          'kind': 'submission',
          'at': '2026-10-14T08:00:00Z',
          'submission': {'count': 5, 'channel': 'in_person'},
        },
        {
          'id': 'ev-created',
          'kind': 'case_created',
          'at': '2026-10-10T08:00:00Z',
        },
      ];
      stubPage(items, nextCursor: 'page2');

      final page = await repository.getHistory(caseId: caseId);

      expect(page.nextCursor, 'page2');
      expect(page.hasMore, isTrue);
      expect(page.items, [
        HistoryResponse(
          id: 'ev-response',
          at: DateTime.utc(2026, 10, 28, 10),
          submissionId: 'sub-5',
          templateId: 'pet_arrest_accounts_property',
          response: SubmissionResponse.refusal,
          appealDueAt: DateTime(2026, 11, 7),
        ),
        HistoryPlanVersion(
          id: 'ev-plan',
          at: DateTime.utc(2026, 10, 14, 10, 1),
          version: 2,
          turnId: 'turn-2',
          stepsCount: 4,
          documentsCount: 4,
          isCurrent: true,
        ),
        HistoryTurn(
          id: 'ev-turn',
          at: DateTime.utc(2026, 10, 14, 10),
          digest: TurnDigest(
            turnId: 'turn-2',
            caseId: caseId,
            index: 2,
            status: TurnStatus.ready,
            gist: gist,
            isFirst: false,
            clarificationsCount: 3,
            planVersion: 2,
            isResumable: false,
            createdAt: DateTime.utc(2026, 10, 14, 10),
          ),
          clarifications: const [
            Clarification(
              questionId: 'q5_1',
              answer: NullAnswerValue(),
              isAssumed: true,
            ),
            Clarification(
              questionId: 'q5_6',
              answer: StringAnswerValue('yes'),
              isAssumed: false,
            ),
            Clarification(
              questionId: 'q7_2',
              answer: StringListAnswerValue(['no_response']),
              isAssumed: false,
            ),
          ],
        ),
        HistorySubmission(
          id: 'ev-submission',
          at: DateTime.utc(2026, 10, 14, 8),
          count: 5,
          channels: {SubmissionChannel.inPerson},
        ),
        HistoryCaseCreated(id: 'ev-created', at: DateTime.utc(2026, 10, 10, 8)),
      ]);
      verify(() => remote.getEvents(caseId: caseId)).called(1);
    });

    test('курсор уходит в запрос, последняя страница — без курсора', () async {
      stubPage([
        {
          'id': 'ev-created',
          'kind': 'case_created',
          'at': '2026-10-10T08:00:00Z',
        },
      ]);

      final page = await repository.getHistory(caseId: caseId, cursor: 'page2');

      expect(page.hasMore, isFalse);
      verify(() => remote.getEvents(caseId: caseId, cursor: 'page2')).called(1);
    });

    test('ход без итога: gist null, failure.code timeout', () async {
      stubPage([
        {
          'id': 'ev-turn',
          'kind': 'turn',
          'at': '2026-10-14T10:00:00Z',
          'turn': digest(status: 'failed', failure: {'code': 'timeout'}),
        },
      ]);

      final item =
          (await repository.getHistory(caseId: caseId)).items.single
              as HistoryTurn;

      expect(item.digest.status, TurnStatus.failed);
      expect(item.digest.failureCode, TurnFailureCode.timeout);
      expect(item.digest.gist, isNull);
      expect(item.digest.planVersion, isNull);
      expect(item.clarifications, isEmpty);
    });

    test(
      'незнакомые значения enum — unknown, ответ незнакомой формы — null',
      () async {
        stubPage([
          {
            'id': 'ev-turn',
            'kind': 'turn',
            'at': '2026-10-14T10:00:00Z',
            'turn': digest(
              status: 'future_status',
              clarifications: [
                {'question_id': 'q3_1', 'answer': 320000, 'assumed': false},
              ],
            ),
          },
          {
            'id': 'ev-submission',
            'kind': 'submission',
            'at': '2026-10-14T08:00:00Z',
            'submission': {'count': 1, 'channel': 'pigeon'},
          },
        ]);

        final items = (await repository.getHistory(caseId: caseId)).items;

        final turn = items.first as HistoryTurn;
        expect(turn.digest.status, TurnStatus.unknown);
        expect(turn.clarifications.single.answer, isNull);
        expect((items.last as HistorySubmission).channels, {
          SubmissionChannel.unknown,
        });
      },
    );
  });

  group('document_prepared (AG-0046)', () {
    test('один документ и набор — HistoryDocumentsPrepared', () async {
      stubPage([
        {
          'id': 'ev-all',
          'kind': 'document_prepared',
          'at': '2026-10-29T12:00:00Z',
          'document_prepared': {
            'template_ids': ['req_a', 'req_b', 'complaint_c'],
          },
        },
        {
          'id': 'ev-one',
          'kind': 'document_prepared',
          'at': '2026-10-29T11:00:00Z',
          'document_prepared': {
            'template_ids': ['req_a'],
          },
        },
      ]);

      final page = await repository.getHistory(caseId: caseId);

      expect(page.items, [
        HistoryDocumentsPrepared(
          id: 'ev-all',
          at: DateTime.utc(2026, 10, 29, 12),
          templateIds: const ['req_a', 'req_b', 'complaint_c'],
        ),
        HistoryDocumentsPrepared(
          id: 'ev-one',
          at: DateTime.utc(2026, 10, 29, 11),
          templateIds: const ['req_a'],
        ),
      ]);
    });

    test('без блока или с пустым списком — пропуск', () async {
      stubPage([
        {
          'id': 'ev-no-block',
          'kind': 'document_prepared',
          'at': '2026-10-29T12:00:00Z',
        },
        {
          'id': 'ev-empty',
          'kind': 'document_prepared',
          'at': '2026-10-29T11:00:00Z',
          'document_prepared': {'template_ids': <String>[]},
        },
        {
          'id': 'ev-created',
          'kind': 'case_created',
          'at': '2026-10-10T08:00:00Z',
        },
      ]);

      final page = await repository.getHistory(caseId: caseId);

      expect(page.items.map((item) => item.id), ['ev-created']);
    });
  });

  group('markDocumentsPrepared (AG-0046)', () {
    void stubMark() => when(
      () => remote.markDocumentsPrepared(
        caseId: any(named: 'caseId'),
        request: any(named: 'request'),
      ),
    ).thenAnswer((_) async {});

    test('тело — набор, action провода и день', () async {
      stubMark();

      await repository.markDocumentsPrepared(
        caseId: caseId,
        templateIds: const ['req_a'],
        action: PreparedDocumentsAction.share,
        localDate: DateTime(2026, 11, 19),
      );

      final request =
          verify(
                () => remote.markDocumentsPrepared(
                  caseId: caseId,
                  request: captureAny(named: 'request'),
                ),
              ).captured.single
              as DocumentsPreparedRequest;
      expect(request.toJson(), {
        'template_ids': ['req_a'],
        'action': 'share',
        'local_date': '2026-11-19',
      });
    });

    test('404 — CaseNotFoundFailure, сеть — как пришла', () async {
      when(
        () => remote.markDocumentsPrepared(
          caseId: any(named: 'caseId'),
          request: any(named: 'request'),
        ),
      ).thenThrow(
        const ServerFailure<ServerError>(
          statusCode: 404,
          model: ServerError(code: 'case_not_found', message: 'Case not found'),
        ),
      );

      await expectLater(
        repository.markDocumentsPrepared(
          caseId: caseId,
          templateIds: const ['req_a'],
          action: PreparedDocumentsAction.download,
          localDate: DateTime(2026, 11, 19),
        ),
        throwsA(isA<CaseNotFoundFailure>()),
      );

      when(
        () => remote.markDocumentsPrepared(
          caseId: any(named: 'caseId'),
          request: any(named: 'request'),
        ),
      ).thenThrow(const NoConnectionFailure());

      await expectLater(
        repository.markDocumentsPrepared(
          caseId: caseId,
          templateIds: const ['req_a'],
          action: PreparedDocumentsAction.download,
          localDate: DateTime(2026, 11, 19),
        ),
        throwsA(isA<NoConnectionFailure>()),
      );
    });
  });

  group('пропуск (D15)', () {
    test(
      'незнакомый вид и событие без блока — пропуск, страница цела',
      () async {
        stubPage([
          {'id': 'ev-fact', 'kind': 'fact_edit', 'at': '2026-10-20T10:00:00Z'},
          {
            'id': 'ev-plan',
            'kind': 'plan_version',
            'at': '2026-10-14T10:00:00Z',
          },
          {
            'id': 'ev-created',
            'kind': 'case_created',
            'at': '2026-10-10T08:00:00Z',
          },
        ]);

        final page = await repository.getHistory(caseId: caseId);

        expect(page.items.map((item) => item.id), ['ev-created']);
        expect(logger.messages, hasLength(2));
      },
    );

    test('элемент не объект — пропуск, страница цела', () async {
      stubPage([
        'ev-broken',
        null,
        {
          'id': 'ev-created',
          'kind': 'case_created',
          'at': '2026-10-10T08:00:00Z',
        },
      ]);

      final page = await repository.getHistory(caseId: caseId);

      expect(page.items.map((item) => item.id), ['ev-created']);
      expect(logger.messages, hasLength(2));
    });

    test('событие не по схеме — пропуск, в лог без сути и ответов', () async {
      stubPage([
        {
          'id': 'ev-turn',
          'kind': 'turn',
          'at': '2026-10-14T10:00:00Z',
          'turn': {...digest(gist: gist), 'index': 'два'},
        },
        {
          'id': 'ev-created',
          'kind': 'case_created',
          'at': '2026-10-10T08:00:00Z',
        },
      ]);

      final page = await repository.getHistory(caseId: caseId);

      expect(page.items.map((item) => item.id), ['ev-created']);
      expect(logger.messages.single, contains('ev-turn'));
      expect(logger.messages.single, isNot(contains(gist)));
    });
  });

  group('ошибки', () {
    void stubFailure(AppFailure failure) => when(
      () => remote.getEvents(
        caseId: any(named: 'caseId'),
        cursor: any(named: 'cursor'),
      ),
    ).thenThrow(failure);

    test('404 — CaseNotFoundFailure', () async {
      stubFailure(
        const ServerFailure<ServerError>(
          statusCode: 404,
          model: ServerError(code: 'case_not_found', message: 'Case not found'),
        ),
      );

      await expectLater(
        repository.getHistory(caseId: caseId),
        throwsA(isA<CaseNotFoundFailure>()),
      );
    });

    test('нет сети и 5xx — как пришли', () async {
      stubFailure(const NoConnectionFailure());

      await expectLater(
        repository.getHistory(caseId: caseId),
        throwsA(isA<NoConnectionFailure>()),
      );
    });
  });
}
