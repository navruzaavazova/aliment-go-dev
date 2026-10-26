import 'package:case_data/data/case_urls.dart';
import 'package:case_data/data/data_source/cases_remote_data_source.dart';
import 'package:case_data/data/dto/case_response.dart';
import 'package:case_data/data/dto/case_summary_response.dart';
import 'package:case_data/domain/entities/case_status.dart';
import 'package:case_data/domain/entities/plan_status.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';

class _MockRestClient extends Mock implements RestClientService {}

void main() {
  late _MockRestClient restClient;
  late CasesRemoteDataSourceImpl dataSource;

  const caseId = '0aa00009-0000-4000-8000-000000000001';
  const caseJson = <String, dynamic>{
    'id': caseId,
    'title': 'Дело о взыскании алиментов',
    'status': 'draft',
    'plan_status': 'none',
    'created_at': '2026-01-01T00:00:00Z',
    'updated_at': '2026-01-02T00:00:00Z',
    'facts': {
      'schema_version': 1,
      'alimony': {'kind': 'share', 'share': '1/4'},
    },
  };

  setUp(() {
    restClient = _MockRestClient();
    dataSource = CasesRemoteDataSourceImpl(restClient: restClient);
  });

  /// Заглушка отдаёт тело через парсер вызова: проверяем и адрес, и то,
  /// что парсер собирает нужный DTO.
  void stubPost(Map<String, dynamic> json) =>
      when(
        () => restClient.post<CaseResponse>(
          any(),
          body: any(named: 'body'),
          options: any(named: 'options'),
          parser: any(named: 'parser'),
        ),
      ).thenAnswer((invocation) async {
        final parser =
            invocation.namedArguments[#parser] as DataParser<CaseResponse>;

        return parser.parse(json);
      });

  void stubPatch(Map<String, dynamic> json) =>
      when(
        () => restClient.patch<CaseResponse>(
          any(),
          body: any(named: 'body'),
          options: any(named: 'options'),
          parser: any(named: 'parser'),
        ),
      ).thenAnswer((invocation) async {
        final parser =
            invocation.namedArguments[#parser] as DataParser<CaseResponse>;

        return parser.parse(json);
      });

  group('createCase', () {
    test('POST на /cases, факты — в поле facts, ключ — в заголовке', () async {
      stubPost(caseJson);

      const facts = <String, Object?>{
        'schema_version': 1,
        'creditor': {'full_name': 'Иванова А. П.'},
      };

      final response = await dataSource.createCase(
        facts,
        idempotencyKey: 'key-1',
      );

      expect(response.id, caseId);
      expect(response.status, CaseStatus.draft);
      expect(response.planStatus, PlanStatus.none);
      expect(response.facts.alimony?.share, '1/4');
      final options =
          verify(
                () => restClient.post<CaseResponse>(
                  CaseUrls.cases,
                  body: const {
                    'facts': {
                      'schema_version': 1,
                      'creditor': {'full_name': 'Иванова А. П.'},
                    },
                  },
                  options: captureAny(named: 'options'),
                  parser: any(named: 'parser'),
                ),
              ).captured.single
              as Options;

      // Повтор с тем же ключом отдаёт то же дело, а не второе (D45).
      expect(options.headers, {'Idempotency-Key': 'key-1'});
    });

    test('ошибка сети пробрасывается как есть', () async {
      when(
        () => restClient.post<CaseResponse>(
          any(),
          body: any(named: 'body'),
          options: any(named: 'options'),
          parser: any(named: 'parser'),
        ),
      ).thenThrow(const NoConnectionFailure());

      const facts = <String, Object?>{'schema_version': 1};

      expect(
        () => dataSource.createCase(facts, idempotencyKey: 'key-1'),
        throwsA(isA<NoConnectionFailure>()),
      );
    });
  });

  group('patchFacts', () {
    test('PATCH по адресу дела, тело — сам патч, тип — merge-patch', () async {
      stubPatch(caseJson);

      final response = await dataSource.patchFacts(
        caseId: caseId,
        patch: const {
          'debtor': {'address_actual': null},
        },
      );

      expect(response.id, caseId);

      final invocation = verify(
        () => restClient.patch<CaseResponse>(
          CaseUrls.facts(caseId),
          body: const {
            'debtor': {'address_actual': null},
          },
          options: captureAny(named: 'options'),
          parser: any(named: 'parser'),
        ),
      )..called(1);
      final options = invocation.captured.single as Options;

      expect(options.contentType, 'application/merge-patch+json');
    });

    test('404 удалённого дела доходит до вызывающего', () async {
      when(
        () => restClient.patch<CaseResponse>(
          any(),
          body: any(named: 'body'),
          options: any(named: 'options'),
          parser: any(named: 'parser'),
        ),
      ).thenThrow(
        const ServerFailure<ServerError>(
          statusCode: 404,
          model: ServerError(code: 'case_not_found', message: 'Case not found'),
        ),
      );

      expect(
        () => dataSource.patchFacts(caseId: caseId, patch: const {}),
        throwsA(
          isA<ServerFailure<ServerError>>().having(
            (failure) => failure.model.code,
            'code',
            'case_not_found',
          ),
        ),
      );
    });

    test('422 валидации доходит до вызывающего', () async {
      when(
        () => restClient.patch<CaseResponse>(
          any(),
          body: any(named: 'body'),
          options: any(named: 'options'),
          parser: any(named: 'parser'),
        ),
      ).thenThrow(
        const ServerFailure<ServerError>(
          statusCode: 422,
          model: ServerError(
            code: 'validation_error',
            message: 'Request validation failed',
          ),
        ),
      );

      expect(
        () => dataSource.patchFacts(caseId: caseId, patch: const {}),
        throwsA(
          isA<ServerFailure<ServerError>>().having(
            (failure) => failure.statusCode,
            'statusCode',
            422,
          ),
        ),
      );
    });
  });

  group('listCases (D68)', () {
    test('GET списка — дела из items', () async {
      when(
        () => restClient.get<List<CaseSummaryResponse>>(
          any(),
          parser: any(named: 'parser'),
        ),
      ).thenAnswer((invocation) async {
        final parser =
            invocation.namedArguments[#parser]
                as DataParser<List<CaseSummaryResponse>>;

        return parser.parse({
          'items': [
            {
              'id': caseId,
              'title': 'Дело о взыскании алиментов',
              'status': 'draft',
              'plan_status': 'none',
              'active_turn_id': null,
              'next_action': null,
              'created_at': '2026-01-01T00:00:00Z',
              'updated_at': '2026-01-02T00:00:00Z',
            },
          ],
        });
      });

      final response = await dataSource.listCases();

      expect(response.single.id, caseId);
      verify(
        () => restClient.get<List<CaseSummaryResponse>>(
          CaseUrls.cases,
          parser: any(named: 'parser'),
        ),
      ).called(1);
    });

    test('пусто — пустой список', () async {
      when(
        () => restClient.get<List<CaseSummaryResponse>>(
          any(),
          parser: any(named: 'parser'),
        ),
      ).thenAnswer((invocation) async {
        final parser =
            invocation.namedArguments[#parser]
                as DataParser<List<CaseSummaryResponse>>;

        return parser.parse({'items': <Object>[]});
      });

      expect(await dataSource.listCases(), isEmpty);
    });
  });

  group('getCase', () {
    test('GET по адресу дела — дело разобрано', () async {
      when(
        () => restClient.get<CaseResponse>(any(), parser: any(named: 'parser')),
      ).thenAnswer((invocation) async {
        final parser =
            invocation.namedArguments[#parser] as DataParser<CaseResponse>;

        return parser.parse(caseJson);
      });

      final response = await dataSource.getCase(caseId: caseId);

      expect(response.id, caseId);
      verify(
        () => restClient.get<CaseResponse>(
          CaseUrls.caseById(caseId),
          parser: any(named: 'parser'),
        ),
      ).called(1);
      expect(CaseUrls.caseById(caseId), '/api/v1/cases/$caseId');
    });
  });
  group('addSubmission', () {
    test('POST на /submissions дела, тело — подача как есть', () async {
      stubPost(caseJson);

      const submission = <String, Object?>{
        'template_id': 'req_ip_status_info',
        'submitted_at': '2026-10-08',
        'channel': 'post',
        'delivered_at': '2026-10-12',
        'response': 'none',
        'response_at': null,
        'refusal_kind': null,
      };

      final response = await dataSource.addSubmission(
        caseId: caseId,
        submission: submission,
      );

      expect(response.id, caseId);
      verify(
        () => restClient.post<CaseResponse>(
          CaseUrls.submissions(caseId),
          body: submission,
          options: any(named: 'options'),
          parser: any(named: 'parser'),
        ),
      ).called(1);
      expect(CaseUrls.submissions(caseId), '/api/v1/cases/$caseId/submissions');
    });
  });

  group('updateSubmission и deleteSubmission (D63)', () {
    const submissionId = '5b0c0023-0000-4000-8000-000000000001';

    T parse<T>(Invocation invocation) =>
        (invocation.namedArguments[#parser] as DataParser<T>).parse(caseJson);

    test('PUT на подачу дела, тело — подача как есть', () async {
      when(
        () => restClient.put<CaseResponse>(
          any(),
          body: any(named: 'body'),
          parser: any(named: 'parser'),
        ),
      ).thenAnswer((invocation) async => parse<CaseResponse>(invocation));

      const submission = <String, Object?>{
        'id': submissionId,
        'template_id': 'req_ip_status_info',
        'submitted_at': '2026-10-08',
        'channel': 'post',
        'delivered_at': null,
        'response': 'none',
        'response_at': null,
        'refusal_kind': null,
      };

      final response = await dataSource.updateSubmission(
        caseId: caseId,
        submissionId: submissionId,
        submission: submission,
      );

      expect(response.id, caseId);
      verify(
        () => restClient.put<CaseResponse>(
          CaseUrls.submission(caseId, submissionId),
          body: submission,
          parser: any(named: 'parser'),
        ),
      ).called(1);
      expect(
        CaseUrls.submission(caseId, submissionId),
        '/api/v1/cases/$caseId/submissions/$submissionId',
      );
    });

    test('DELETE на подачу дела, ответ — дело', () async {
      when(
        () => restClient.delete<CaseResponse>(
          any(),
          parser: any(named: 'parser'),
        ),
      ).thenAnswer((invocation) async => parse<CaseResponse>(invocation));

      final response = await dataSource.deleteSubmission(
        caseId: caseId,
        submissionId: submissionId,
      );

      expect(response.id, caseId);
      verify(
        () => restClient.delete<CaseResponse>(
          CaseUrls.submission(caseId, submissionId),
          parser: any(named: 'parser'),
        ),
      ).called(1);
    });
  });
}
