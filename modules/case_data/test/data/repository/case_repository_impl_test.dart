import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/data/data_source/cases_remote_data_source.dart';
import 'package:case_data/data/dto/case_response.dart';
import 'package:case_data/data/repository/case_repository_impl.dart';
import 'package:case_data/domain/entities/case_status.dart';
import 'package:case_data/domain/entities/facts_patch.dart';
import 'package:case_data/domain/entities/plan_status.dart';
import 'package:case_data/domain/failures/case_not_found_failure.dart';
import 'package:case_data/domain/failures/field_validation_failure.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';

class _MockRemoteDataSource extends Mock implements CasesRemoteDataSource {}

void main() {
  late _MockRemoteDataSource remote;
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
    repository = CaseRepositoryImpl(remoteDataSource: remote);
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
}
