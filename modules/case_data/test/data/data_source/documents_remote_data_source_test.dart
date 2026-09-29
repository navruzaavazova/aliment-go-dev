import 'package:case_data/data/data_source/documents_remote_data_source.dart';
import 'package:case_data/data/dto/document_response.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';

class _MockRestClient extends Mock implements RestClientService {}

void main() {
  late _MockRestClient restClient;
  late DocumentsRemoteDataSourceImpl dataSource;

  const caseId = '0aa00017-0000-4000-8000-000000000001';

  setUp(() {
    restClient = _MockRestClient();
    dataSource = DocumentsRemoteDataSourceImpl(restClient: restClient);
  });

  void stubPost(Map<String, dynamic> json) =>
      when(
        () => restClient.post<DocumentResponse>(
          any(),
          body: any(named: 'body'),
          parser: any(named: 'parser'),
        ),
      ).thenAnswer((invocation) async {
        final parser =
            invocation.namedArguments[#parser] as DataParser<DocumentResponse>;

        return parser.parse(json);
      });

  test('POST на документ дела без тела, ready со ссылкой', () async {
    stubPost({
      'id': '0aa00017-0000-4000-8000-000000000002',
      'case_id': caseId,
      'plan_id': null,
      'template_id': 'complaint_osp_inaction',
      'status': 'ready',
      'missing_fields': <String>[],
      'generated_at': '2026-09-29T10:00:00Z',
      'file': {
        'url': 'https://files.test/a.docx?sig=1',
        'expires_at': '2026-09-29T10:15:00Z',
        'file_name': 'Жалоба начальнику ОСП.docx',
      },
    });

    final response = await dataSource.render(
      caseId: caseId,
      templateId: 'complaint_osp_inaction',
    );

    expect(response.status, DocumentStatusDto.ready);
    expect(response.file?.url, 'https://files.test/a.docx?sig=1');
    expect(response.file?.fileName, 'Жалоба начальнику ОСП.docx');
    final captured = verify(
      () => restClient.post<DocumentResponse>(
        captureAny(),
        body: captureAny(named: 'body'),
        parser: any(named: 'parser'),
      ),
    ).captured;
    expect(captured, [
      '/api/v1/cases/$caseId/documents/complaint_osp_inaction',
      null,
    ]);
  });

  test('missing_fields без ссылки; незнакомый статус — unknown', () async {
    stubPost({
      'template_id': 'req_search',
      'status': 'missing_fields',
      'missing_fields': ['claimant.passport'],
      'file': null,
    });
    final missing = await dataSource.render(
      caseId: caseId,
      templateId: 'req_search',
    );
    expect(missing.status, DocumentStatusDto.missingFields);
    expect(missing.missingFields, ['claimant.passport']);
    expect(missing.file, isNull);

    stubPost({
      'template_id': 'req_search',
      'status': 'rendering',
      'missing_fields': <String>[],
      'file': null,
    });
    final unknown = await dataSource.render(
      caseId: caseId,
      templateId: 'req_search',
    );
    expect(unknown.status, DocumentStatusDto.unknown);
  });
}
