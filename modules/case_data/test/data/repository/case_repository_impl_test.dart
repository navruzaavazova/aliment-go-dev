import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/data/data_source/cases_remote_data_source.dart';
import 'package:case_data/data/dto/case_response.dart';
import 'package:case_data/data/dto/case_summary_response.dart';
import 'package:case_data/data/mapper/case_summary_mapper.dart';
import 'package:case_data/data/repository/case_repository_impl.dart';
import 'package:case_data/data/service/case_list_cache_reset.dart';
import 'package:case_data/data/storage/case_list_cache.dart';
import 'package:case_data/domain/entities/case_patch.dart';
import 'package:case_data/domain/entities/case_status.dart';
import 'package:case_data/domain/entities/facts_patch.dart';
import 'package:case_data/domain/entities/next_action_kind.dart';
import 'package:case_data/domain/entities/plan_status.dart';
import 'package:case_data/domain/failures/case_archived_failure.dart';
import 'package:case_data/domain/failures/case_not_found_failure.dart';
import 'package:case_data/domain/failures/field_validation_failure.dart';
import 'package:case_data/domain/failures/submission_gone_failure.dart';
import 'package:case_data/domain/failures/turn_in_progress_failure.dart';
import 'package:common_base/storage.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';

class _MockRemoteDataSource extends Mock implements CasesRemoteDataSource {}

class _MemorySecureStorage implements SecureStorage {
  final Map<String, String> values = {};

  @override
  Future<String?> getValue(StorageKey key) async => values[key.key];

  @override
  Future<void> setValue(StorageKey key, String value) async =>
      values[key.key] = value;

  @override
  Future<void> deleteValue(StorageKey key) async => values.remove(key.key);
}

class _MockLogger extends Mock implements Logger {}

void main() {
  late _MockRemoteDataSource remote;
  late _MemorySecureStorage storage;
  late CaseRepositoryImpl repository;

  const caseId = '0aa00009-0000-4000-8000-000000000001';

  final response = CaseResponse.fromJson(const {
    'id': caseId,
    'title': 'Дело о взыскании алиментов',
    'status': 'draft',
    'plan_status': 'none',
    'created_at': '2026-01-01T00:00:00Z',
    'updated_at': '2026-01-02T00:00:00Z',
    'facts': {
      'schema_version': 1,
      'children': [
        {'full_name': 'Иванов Пётр', 'birth_date': '2018-05-01'},
      ],
      'submissions': [
        {
          'template_id': 'req_ip_status_info',
          'submitted_at': '2026-09-01',
          'channel': 'in_person',
          'delivered_at': '2026-09-03',
        },
      ],
      'situation': {'text': 'Пристав бездействует'},
    },
  });

  setUp(() {
    remote = _MockRemoteDataSource();
    storage = _MemorySecureStorage();
    repository = CaseRepositoryImpl(
      remoteDataSource: remote,
      cache: CaseListCache(storage: storage, logger: _MockLogger()),
    );
  });

  group('listCases (D68)', () {
    test('карточки дел — в порядке сервера, с поводом', () async {
      when(() => remote.listCases()).thenAnswer(
        (_) async => [
          CaseSummaryResponse.fromJson(const {
            'id': 'case-2',
            'title': 'Второе дело',
            'status': 'active',
            'plan_status': 'stale',
            'active_turn_id': null,
            'next_action': {
              'kind': 'plan_stale',
              'turn_id': 'turn-2',
              'submission_id': null,
              'template_id': null,
              'in_plan': null,
              'due_at': null,
              'documents': null,
            },
            'created_at': '2026-10-01T00:00:00Z',
            'updated_at': '2026-10-03T00:00:00Z',
          }),
          CaseSummaryResponse.fromJson(const {
            'id': caseId,
            'title': 'Дело о взыскании алиментов',
            'status': 'draft',
            'plan_status': 'none',
            'active_turn_id': null,
            'next_action': null,
            'created_at': '2026-01-01T00:00:00Z',
            'updated_at': '2026-01-02T00:00:00Z',
          }),
        ],
      );

      final result = await repository.listCases();

      expect(result.map((item) => item.id), ['case-2', caseId]);
      expect(result.first.nextAction?.kind, NextActionKind.planStale);
      expect(result.last.nextAction, isNull);
    });

    test('ошибки — как пришли', () async {
      when(() => remote.listCases()).thenThrow(const NoConnectionFailure());

      await expectLater(
        repository.listCases(),
        throwsA(isA<NoConnectionFailure>()),
      );
    });
  });

  group('updateCase и deleteCase (AG-0031)', () {
    ServerFailure<ServerError> conflict(
      String code, [
      Map<String, dynamic>? details,
    ]) => ServerFailure<ServerError>(
      statusCode: 409,
      model: ServerError(
        message: code,
        code: code,
        details: {'code': code, ...?details},
      ),
    );

    void whenUpdate() => when(
      () => remote.updateCase(
        caseId: caseId,
        patch: any(named: 'patch'),
      ),
    ).thenAnswer((_) async => response);

    test('своё название — custom_title в теле', () async {
      whenUpdate();

      final result = await repository.updateCase(
        caseId: caseId,
        patch: const CaseRename('Мой иск'),
      );

      expect(result.id, caseId);
      verify(
        () => remote.updateCase(
          caseId: caseId,
          patch: {'custom_title': 'Мой иск'},
        ),
      ).called(1);
    });

    test('название из плана — custom_title: null уходит явно', () async {
      whenUpdate();

      await repository.updateCase(
        caseId: caseId,
        patch: const CaseRename(null),
      );

      verify(
        () => remote.updateCase(caseId: caseId, patch: {'custom_title': null}),
      ).called(1);
    });

    test('завершить и вернуть — только status', () async {
      whenUpdate();

      await repository.updateCase(
        caseId: caseId,
        patch: const CaseArchive(isArchived: true),
      );
      await repository.updateCase(
        caseId: caseId,
        patch: const CaseArchive(isArchived: false),
      );

      verify(
        () => remote.updateCase(caseId: caseId, patch: {'status': 'archived'}),
      ).called(1);
      verify(
        () => remote.updateCase(caseId: caseId, patch: {'status': 'active'}),
      ).called(1);
    });

    test('409: case_archived и turn_in_progress — ошибки домена', () async {
      when(
        () => remote.updateCase(
          caseId: caseId,
          patch: any(named: 'patch'),
        ),
      ).thenThrow(conflict('case_archived'));
      await expectLater(
        repository.updateCase(caseId: caseId, patch: const CaseRename('x')),
        throwsA(isA<CaseArchivedFailure>()),
      );

      when(
        () => remote.updateCase(
          caseId: caseId,
          patch: any(named: 'patch'),
        ),
      ).thenThrow(conflict('turn_in_progress', {'turn_id': 't-1'}));
      await expectLater(
        repository.updateCase(
          caseId: caseId,
          patch: const CaseArchive(isArchived: true),
        ),
        throwsA(const TurnInProgressFailure(turnId: 't-1')),
      );
    });

    test('409 case_archived и у фактов, и у подач', () async {
      when(
        () => remote.patchFacts(
          caseId: caseId,
          patch: any(named: 'patch'),
        ),
      ).thenThrow(conflict('case_archived'));
      when(
        () => remote.deleteSubmission(
          caseId: caseId,
          submissionId: any(named: 'submissionId'),
        ),
      ).thenThrow(conflict('case_archived'));

      await expectLater(
        repository.patchFacts(caseId: caseId, patch: const FactsPatch.empty()),
        throwsA(isA<CaseArchivedFailure>()),
      );
      await expectLater(
        repository.deleteSubmission(caseId: caseId, submissionId: 's-1'),
        throwsA(isA<CaseArchivedFailure>()),
      );
    });

    test('удаление: 204 и 404 — успех, прочее — ошибка', () async {
      when(() => remote.deleteCase(caseId: caseId)).thenAnswer((_) async {});
      await repository.deleteCase(caseId: caseId);

      when(() => remote.deleteCase(caseId: caseId))
          .thenThrow(const NetworkInfraFailure(statusCode: 404));
      await repository.deleteCase(caseId: caseId);

      when(() => remote.deleteCase(caseId: caseId))
          .thenThrow(const NoConnectionFailure());
      await expectLater(
        repository.deleteCase(caseId: caseId),
        throwsA(isA<NoConnectionFailure>()),
      );
    });
  });

  group('кэш списка (Д-104, D70)', () {
    final archived = CaseSummaryResponse.fromJson(const {
      'id': 'case-9',
      'title': 'Иск о взыскании',
      'custom_title': 'Мой иск к Иванову',
      'status': 'archived',
      'archived_at': '2026-10-20T09:00:00Z',
      'plan_status': 'actual',
      'active_turn_id': null,
      'next_action': {
        'kind': 'response_overdue',
        'turn_id': null,
        'submission_id': 'sub-1',
        'template_id': 'req_ip_status_info',
        'in_plan': true,
        'due_at': '2026-10-10',
        'deadline_kind': 'reply',
        'deadline_total': 10,
        'elapsed': 12,
        'documents': null,
      },
      'digest': {
        'debtor_short_name': 'Иванов И. И.',
        'submissions': 5,
        'plan_version': 2,
        'documents': 14,
        'counts': {
          'appeals': 1,
          'missing_data': 0,
          'ready_to_submit': 2,
          'awaiting_reply': 3,
        },
        'nearest_reply': {
          'submission_id': 'sub-1',
          'due_at': '2026-10-10',
          'deadline_kind': 'reply',
          'deadline_total': 10,
          'elapsed': 12,
        },
        'facts_updated_at': '2026-10-01T00:00:00Z',
      },
      'created_at': '2026-01-01T00:00:00Z',
      'updated_at': '2026-10-20T09:00:00Z',
    });

    test('удачный ответ ложится в кэш и читается обратно тем же', () async {
      when(() => remote.listCases()).thenAnswer((_) async => [archived]);

      final fresh = await repository.listCases();

      expect(await repository.cachedCases(), fresh);
      final cached = (await repository.cachedCases())!.single;
      expect(cached.displayTitle, 'Мой иск к Иванову');
      expect(cached.isArchived, isTrue);
      expect(cached.archivedAt, DateTime.utc(2026, 10, 20, 9));
      expect(cached.digest.planVersion, 2);
      expect(cached.digest.documents, 14);
    });

    test('сбой запроса кэш не трогает', () async {
      when(() => remote.listCases()).thenAnswer((_) async => [archived]);
      await repository.listCases();
      when(() => remote.listCases()).thenThrow(const NoConnectionFailure());

      await expectLater(repository.listCases(), throwsA(anything));

      expect(await repository.cachedCases(), hasLength(1));
    });

    test('кэша нет или он битый — null, без ошибки', () async {
      expect(await repository.cachedCases(), isNull);

      storage.values['case_list_cache'] = '{broken';

      expect(await repository.cachedCases(), isNull);
    });

    test('шапка S3 — дело по id; чужого id нет', () async {
      when(() => remote.listCases()).thenAnswer((_) async => [archived]);
      await repository.listCases();

      expect((await repository.cachedSummary('case-9'))?.id, 'case-9');
      expect(await repository.cachedSummary('case-1'), isNull);
    });

    test('сброс стирает кэш', () async {
      when(() => remote.listCases()).thenAnswer((_) async => [archived]);
      await repository.listCases();

      await CaseListCacheReset(
        secureStorage: storage,
        logger: _MockLogger(),
      ).clear();

      expect(await repository.cachedCases(), isNull);
    });
  });

  group('новые поля дела (AG-0031)', () {
    test('без custom_title и archived_at — название из плана, в работе', () {
      final item = CaseSummaryResponse.fromJson(const {
        'id': 'case-1',
        'title': 'Из плана',
        'status': 'active',
        'plan_status': 'none',
        'created_at': '2026-01-01T00:00:00Z',
        'updated_at': '2026-01-02T00:00:00Z',
      }).toEntity();

      expect(item.displayTitle, 'Из плана');
      expect(item.isArchived, isFalse);
      expect(item.digest.planVersion, isNull);
      expect(item.digest.documents, 0);
    });

    test('незнакомый статус — как в работе', () {
      final item = CaseSummaryResponse.fromJson(const {
        'id': 'case-1',
        'title': 'Из плана',
        'status': 'paused',
        'plan_status': 'none',
        'created_at': '2026-01-01T00:00:00Z',
        'updated_at': '2026-01-02T00:00:00Z',
      }).toEntity();

      expect(item.status, CaseStatus.unknown);
      expect(item.isArchived, isFalse);
    });

    test(
      'getCase: своё название, завершение и сводка — и у дела целиком',
      () async {
        when(() => remote.getCase(caseId: caseId)).thenAnswer(
          (_) async => CaseResponse.fromJson(const {
            'id': caseId,
            'title': 'Из плана',
            'custom_title': 'Моё',
            'status': 'archived',
            'archived_at': '2026-10-20T09:00:00Z',
            'plan_status': 'actual',
            'created_at': '2026-01-01T00:00:00Z',
            'updated_at': '2026-01-02T00:00:00Z',
            'facts': {'schema_version': 1},
            'digest': {'submissions': 5, 'plan_version': 2, 'documents': 14},
          }),
        );

        final item = await repository.getCase(caseId: caseId);

        expect(item.displayTitle, 'Моё');
        expect(item.isArchived, isTrue);
        expect(item.digest.planVersion, 2);
        expect(item.digest.documents, 14);
        expect(item.digest.submissions, 5);
      },
    );
  });

  test('createCase — патч уходит как факты, ответ становится делом', () async {
    when(
      () => remote.createCase(
        any(),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).thenAnswer((_) async => response);

    final result = await repository.createCase(
      const FactsPatch({
        'schema_version': 1,
        'creditor': {'full_name': 'Иванова А. П.'},
      }),
      idempotencyKey: 'key-1',
    );

    expect(result.id, caseId);
    expect(result.status, CaseStatus.draft);
    expect(result.planStatus, PlanStatus.none);
    expect(result.facts.children.single.fullName, 'Иванов Пётр');
    expect(result.createdAt, DateTime.parse('2026-01-01T00:00:00Z'));
    const sentFacts = <String, Object?>{
      'schema_version': 1,
      'creditor': {'full_name': 'Иванова А. П.'},
    };

    verify(() => remote.createCase(sentFacts, idempotencyKey: 'key-1'))
        .called(1);
  });

  test('patchFacts — id и патч уходят в remote как есть', () async {
    when(
      () => remote.patchFacts(
        caseId: any(named: 'caseId'),
        patch: any(named: 'patch'),
      ),
    ).thenAnswer((_) async => response);

    final result = await repository.patchFacts(
      caseId: caseId,
      patch: const FactsPatch({
        'debtor': {'address_actual': null},
      }),
    );

    expect(result.facts, isA<Facts>());
    verify(
      () => remote.patchFacts(
        caseId: caseId,
        patch: const {
          'debtor': {'address_actual': null},
        },
      ),
    ).called(1);
  });

  test(
    'AppFailure из сети пробрасывается, своей иерархии у дела нет',
    () async {
      when(
        () => remote.createCase(
          any(),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).thenThrow(const NoConnectionFailure());

      await expectLater(
        repository.createCase(
          const FactsPatch.empty(),
          idempotencyKey: 'key-1',
        ),
        throwsA(isA<NoConnectionFailure>()),
      );
    },
  );

  group('patchFacts — 422 (D61)', () {
    When<Future<CaseResponse>> whenPatch() => when(
      () => remote.patchFacts(
        caseId: caseId,
        patch: any(named: 'patch'),
      ),
    );

    Future<void> patch() => repository.patchFacts(
      caseId: caseId,
      patch: FactsPatch.fromPaths(const {'debtor_profile.known_property': '0'}),
    );

    test(
      'validation_error — FieldValidationFailure с текстами у полей',
      () async {
        whenPatch().thenThrow(
          const ServerFailure<ServerError>(
            statusCode: 422,
            model: ServerError(
              message: 'Request validation failed',
              code: 'validation_error',
              details: {
                'code': 'validation_error',
                'fields': ['debtor_profile.known_property', 'debtor.address'],
                'field_messages': {
                  'debtor_profile.known_property': 'Опишите имущество',
                  'broken': 1,
                },
              },
            ),
          ),
        );

        await expectLater(
          patch(),
          throwsA(
            FieldValidationFailure(
              message: 'Request validation failed',
              fields: const ['debtor_profile.known_property', 'debtor.address'],
              fieldMessages: const {
                'debtor_profile.known_property': 'Опишите имущество',
              },
            ),
          ),
        );
      },
    );

    test('validation_error без field_messages — пустые тексты', () async {
      whenPatch().thenThrow(
        const ServerFailure<ServerError>(
          statusCode: 422,
          model: ServerError(
            message: 'invalid',
            code: 'validation_error',
            details: {
              'fields': ['a.b'],
            },
          ),
        ),
      );

      await expectLater(
        patch(),
        throwsA(
          isA<FieldValidationFailure>()
              .having((f) => f.fields, 'fields', ['a.b'])
              .having((f) => f.fieldMessages, 'fieldMessages', isEmpty),
        ),
      );
    });

    test('422 FastAPI без кода и другие статусы — как пришли', () async {
      const fastApi = ServerFailure<ServerError>(
        statusCode: 422,
        model: ServerError(message: 'field required'),
      );
      whenPatch().thenThrow(fastApi);
      await expectLater(patch(), throwsA(fastApi));

      const server = ServerFailure<ServerError>(
        statusCode: 500,
        model: ServerError(message: 'boom', code: 'validation_error'),
      );
      whenPatch().thenThrow(server);
      await expectLater(patch(), throwsA(server));
    });
  });

  group('getCase', () {
    test('дело с подачами и текстом ситуации', () async {
      when(() => remote.getCase(caseId: any(named: 'caseId')))
          .thenAnswer((_) async => response);

      final result = await repository.getCase(caseId: caseId);

      expect(result.title, 'Дело о взыскании алиментов');
      expect(
        result.facts.submissions.single.deliveredAt,
        DateTime.parse('2026-09-03'),
      );
      expect(result.facts.situation?.text, 'Пристав бездействует');
      verify(() => remote.getCase(caseId: caseId)).called(1);
    });

    test('404 case_not_found — CaseNotFoundFailure', () async {
      when(() => remote.getCase(caseId: any(named: 'caseId'))).thenThrow(
        const ServerFailure<ServerError>(
          statusCode: 404,
          model: ServerError(code: 'case_not_found', message: 'Case not found'),
        ),
      );

      await expectLater(
        repository.getCase(caseId: caseId),
        throwsA(isA<CaseNotFoundFailure>()),
      );
    });

    test('прочие ошибки — как пришли', () async {
      when(() => remote.getCase(caseId: any(named: 'caseId')))
          .thenThrow(const NoConnectionFailure());

      await expectLater(
        repository.getCase(caseId: caseId),
        throwsA(isA<NoConnectionFailure>()),
      );
    });
  });
  group('addSubmission (D62)', () {
    final submission = Submission(
      templateId: 'req_ip_status_info',
      submittedAt: DateTime(2026, 10, 8),
      channel: SubmissionChannel.post,
      deliveredAt: DateTime(2026, 10, 12),
    );

    When<Future<CaseResponse>> whenAdd() => when(
      () => remote.addSubmission(
        caseId: any(named: 'caseId'),
        submission: any(named: 'submission'),
      ),
    );

    Future<void> add() =>
        repository.addSubmission(caseId: caseId, submission: submission);

    test('подача уходит JSON-ом контракта, ответ — дело', () async {
      whenAdd().thenAnswer((_) async => response);

      final result = await repository.addSubmission(
        caseId: caseId,
        submission: submission,
      );

      expect(result.id, caseId);
      verify(
        () => remote.addSubmission(
          caseId: caseId,
          submission: const {
            'template_id': 'req_ip_status_info',
            'submitted_at': '2026-10-08',
            'channel': 'post',
            'delivered_at': '2026-10-12',
            'response': 'none',
            'response_at': null,
            'refusal_kind': null,
            'tracking_number': null,
            'response_doc_kind': null,
            'response_number': null,
            'response_essence': null,
            'response_essence_text': null,
          },
        ),
      ).called(1);
    });

    test('404 — CaseNotFoundFailure', () async {
      whenAdd().thenThrow(
        const ServerFailure<ServerError>(
          statusCode: 404,
          model: ServerError(code: 'case_not_found', message: 'Case not found'),
        ),
      );

      await expectLater(add(), throwsA(isA<CaseNotFoundFailure>()));
    });

    test('409 case_archived — CaseArchivedFailure (AG-0031)', () async {
      whenAdd().thenThrow(
        const ServerFailure<ServerError>(
          statusCode: 409,
          model: ServerError(
            message: 'Дело завершено',
            code: 'case_archived',
            details: {'code': 'case_archived'},
          ),
        ),
      );

      await expectLater(
        add(),
        throwsA(const CaseArchivedFailure(message: 'Дело завершено')),
      );
    });

    test('409 с другим кодом — как пришёл', () async {
      const conflict = ServerFailure<ServerError>(
        statusCode: 409,
        model: ServerError(message: 'conflict', code: 'conflict'),
      );
      whenAdd().thenThrow(conflict);

      await expectLater(add(), throwsA(conflict));
    });

    test('422 — FieldValidationFailure с текстами у полей', () async {
      whenAdd().thenThrow(
        const ServerFailure<ServerError>(
          statusCode: 422,
          model: ServerError(
            message: 'invalid',
            code: 'validation_error',
            details: {
              'fields': ['delivered_at'],
              'field_messages': {'delivered_at': 'Дата позже сегодняшней'},
            },
          ),
        ),
      );

      await expectLater(
        add(),
        throwsA(
          FieldValidationFailure(
            message: 'invalid',
            fields: const ['delivered_at'],
            fieldMessages: const {'delivered_at': 'Дата позже сегодняшней'},
          ),
        ),
      );
    });

    test('422 без field_messages — пустые тексты', () async {
      whenAdd().thenThrow(
        const ServerFailure<ServerError>(
          statusCode: 422,
          model: ServerError(
            message: 'invalid',
            code: 'validation_error',
            details: {
              'fields': ['template_id'],
            },
          ),
        ),
      );

      await expectLater(
        add(),
        throwsA(
          isA<FieldValidationFailure>()
              .having((f) => f.fields, 'fields', ['template_id'])
              .having((f) => f.fieldMessages, 'fieldMessages', isEmpty),
        ),
      );
    });

    test('прочие ошибки — как пришли', () async {
      const server = ServerFailure<ServerError>(
        statusCode: 500,
        model: ServerError(message: 'boom'),
      );
      whenAdd().thenThrow(server);
      await expectLater(add(), throwsA(server));

      whenAdd().thenThrow(const NoConnectionFailure());
      await expectLater(add(), throwsA(isA<NoConnectionFailure>()));
    });
  });

  group('updateSubmission (D63)', () {
    const submissionId = '5b0c0023-0000-4000-8000-000000000001';
    final submission = Submission(
      id: submissionId,
      templateId: 'req_ip_status_info',
      submittedAt: DateTime(2026, 10, 8),
      channel: SubmissionChannel.post,
      response: SubmissionResponse.formalReply,
      responseAt: DateTime(2026, 10, 20),
    );

    When<Future<CaseResponse>> whenUpdate() => when(
      () => remote.updateSubmission(
        caseId: any(named: 'caseId'),
        submissionId: any(named: 'submissionId'),
        submission: any(named: 'submission'),
      ),
    );

    Future<void> update() => repository.updateSubmission(
      caseId: caseId,
      submissionId: submissionId,
      submission: submission,
    );

    test('подача уходит JSON-ом контракта, ответ — дело', () async {
      whenUpdate().thenAnswer((_) async => response);

      final result = await repository.updateSubmission(
        caseId: caseId,
        submissionId: submissionId,
        submission: submission,
      );

      expect(result.id, caseId);
      verify(
        () => remote.updateSubmission(
          caseId: caseId,
          submissionId: submissionId,
          submission: const {
            'id': submissionId,
            'template_id': 'req_ip_status_info',
            'submitted_at': '2026-10-08',
            'channel': 'post',
            'delivered_at': null,
            'response': 'formal_reply',
            'response_at': '2026-10-20',
            'refusal_kind': null,
            'tracking_number': null,
            'response_doc_kind': null,
            'response_number': null,
            'response_essence': null,
            'response_essence_text': null,
          },
        ),
      ).called(1);
    });

    test('404 — SubmissionGoneFailure', () async {
      whenUpdate().thenThrow(
        const ServerFailure<ServerError>(
          statusCode: 404,
          model: ServerError(code: 'case_not_found', message: 'Not found'),
        ),
      );

      await expectLater(update(), throwsA(isA<SubmissionGoneFailure>()));
    });

    test('409 case_archived — CaseArchivedFailure (AG-0031)', () async {
      whenUpdate().thenThrow(
        const ServerFailure<ServerError>(
          statusCode: 409,
          model: ServerError(
            message: 'Дело завершено',
            code: 'case_archived',
            details: {'code': 'case_archived'},
          ),
        ),
      );

      await expectLater(
        update(),
        throwsA(const CaseArchivedFailure(message: 'Дело завершено')),
      );
    });

    test('409 с другим кодом — как пришёл', () async {
      const conflict = ServerFailure<ServerError>(
        statusCode: 409,
        model: ServerError(message: 'conflict', code: 'conflict'),
      );
      whenUpdate().thenThrow(conflict);

      await expectLater(update(), throwsA(conflict));
    });

    test('422 — FieldValidationFailure с текстами у полей', () async {
      whenUpdate().thenThrow(
        const ServerFailure<ServerError>(
          statusCode: 422,
          model: ServerError(
            message: 'invalid',
            code: 'validation_error',
            details: {
              'fields': ['response_at'],
              'field_messages': {'response_at': 'Раньше вручения'},
            },
          ),
        ),
      );

      await expectLater(
        update(),
        throwsA(
          FieldValidationFailure(
            message: 'invalid',
            fields: const ['response_at'],
            fieldMessages: const {'response_at': 'Раньше вручения'},
          ),
        ),
      );
    });

    test('422 без field_messages — пустые тексты', () async {
      whenUpdate().thenThrow(
        const ServerFailure<ServerError>(
          statusCode: 422,
          model: ServerError(
            message: 'invalid',
            code: 'validation_error',
            details: {
              'fields': ['delivered_at'],
            },
          ),
        ),
      );

      await expectLater(
        update(),
        throwsA(
          isA<FieldValidationFailure>()
              .having((f) => f.fields, 'fields', ['delivered_at'])
              .having((f) => f.fieldMessages, 'fieldMessages', isEmpty),
        ),
      );
    });

    test('прочие ошибки — как пришли', () async {
      const server = ServerFailure<ServerError>(
        statusCode: 500,
        model: ServerError(message: 'boom'),
      );
      whenUpdate().thenThrow(server);
      await expectLater(update(), throwsA(server));

      whenUpdate().thenThrow(const NoConnectionFailure());
      await expectLater(update(), throwsA(isA<NoConnectionFailure>()));
    });
  });

  group('deleteSubmission (D63)', () {
    const submissionId = '5b0c0023-0000-4000-8000-000000000001';

    When<Future<CaseResponse>> whenDelete() => when(
      () => remote.deleteSubmission(
        caseId: any(named: 'caseId'),
        submissionId: any(named: 'submissionId'),
      ),
    );

    Future<void> delete() =>
        repository.deleteSubmission(caseId: caseId, submissionId: submissionId);

    test('ответ — дело', () async {
      whenDelete().thenAnswer((_) async => response);

      final result = await repository.deleteSubmission(
        caseId: caseId,
        submissionId: submissionId,
      );

      expect(result.id, caseId);
      verify(
        () =>
            remote.deleteSubmission(caseId: caseId, submissionId: submissionId),
      ).called(1);
    });

    test('404 — SubmissionGoneFailure', () async {
      whenDelete().thenThrow(
        const ServerFailure<ServerError>(
          statusCode: 404,
          model: ServerError(message: 'Not found'),
        ),
      );

      await expectLater(delete(), throwsA(isA<SubmissionGoneFailure>()));
    });

    test('прочие ошибки — как пришли, 422 не разбирается', () async {
      const unprocessable = ServerFailure<ServerError>(
        statusCode: 422,
        model: ServerError(message: 'invalid', code: 'validation_error'),
      );
      whenDelete().thenThrow(unprocessable);
      await expectLater(delete(), throwsA(unprocessable));

      whenDelete().thenThrow(const NoConnectionFailure());
      await expectLater(delete(), throwsA(isA<NoConnectionFailure>()));
    });
  });
}
