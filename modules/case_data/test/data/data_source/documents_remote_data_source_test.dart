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

  test('transient_facts — в теле запроса, пустые — без тела', () async {
    stubPost({
      'id': 'doc-1',
      'template_id': 'req_open_enforcement',
      'status': 'missing_fields',
      'missing_fields': <Object>[],
      'file': null,
    });

    await dataSource.render(
      caseId: caseId,
      templateId: 'req_open_enforcement',
      transientFacts: const {
        'creditor': {'snils': '123'},
      },
    );
    await dataSource.render(
      caseId: caseId,
      templateId: 'req_open_enforcement',
      transientFacts: const {},
    );

    final bodies = verify(
      () => restClient.post<DocumentResponse>(
        any(),
        body: captureAny(named: 'body'),
        parser: any(named: 'parser'),
      ),
    ).captured;
    expect(bodies, [
      {
        'transient_facts': {
          'creditor': {'snils': '123'},
        },
      },
      null,
    ]);
  });

  test(
    'missing_fields объектами; незнакомые kind и статус — unknown',
    () async {
      stubPost({
        'id': 'doc-1',
        'template_id': 'req_search',
        'status': 'missing_fields',
        'missing_fields': [
          {
            'field': 'debtor_profile.employer_name',
            'label': 'Место работы должника',
            'hint': null,
            'required': false,
            'kind': 'address',
            'group': null,
            'affects_paragraph': 'об аресте зарплаты',
            'transient': false,
          },
        ],
        'file': null,
      });
      final missing = await dataSource.render(
        caseId: caseId,
        templateId: 'req_search',
      );
      expect(missing.id, 'doc-1');
      expect(missing.status, DocumentStatusDto.missingFields);
      final field = missing.missingFields.single;
      expect(field.field, 'debtor_profile.employer_name');
      expect(field.isRequired, isFalse);
      expect(field.kind, MissingFieldKindDto.unknown);
      expect(field.affectsParagraph, 'об аресте зарплаты');
      expect(field.isTransient, isFalse);
      expect(field.maxLength, isNull);
      expect(field.notice, isNull);
      expect(missing.file, isNull);

      stubPost({
        'id': 'doc-1',
        'template_id': 'req_search',
        'status': 'rendering',
        'missing_fields': <Object>[],
        'file': null,
      });
      final unknown = await dataSource.render(
        caseId: caseId,
        templateId: 'req_search',
      );
      expect(unknown.status, DocumentStatusDto.unknown);
    },
  );

  test(
    'multiline, max_length и notice; незнакомый notice — unknown (D65)',
    () async {
      stubPost({
        'id': 'doc-1',
        'template_id': 'complaint_ufssp_head',
        'status': 'missing_fields',
        'missing_fields': [
          {
            'field': 'complaint.new_circumstances',
            'label': 'Новые обстоятельства о должнике',
            'hint': null,
            'required': false,
            'kind': 'multiline',
            'group': 'Если есть что добавить',
            'affects_paragraph': null,
            'transient': true,
            'max_length': 1000,
            'notice': 'document_only',
          },
          {
            'field': 'enforcement.ufssp.address',
            'label': 'Адрес ГУФССП',
            'hint': null,
            'required': true,
            'kind': 'text',
            'group': 'ГУФССП вашего региона',
            'affects_paragraph': null,
            'transient': false,
            'max_length': null,
            'notice': 'hint_popup',
          },
        ],
        'file': null,
      });

      final response = await dataSource.render(
        caseId: caseId,
        templateId: 'complaint_ufssp_head',
      );

      final [circumstances, address] = response.missingFields;
      expect(circumstances.kind, MissingFieldKindDto.multiline);
      expect(circumstances.maxLength, 1000);
      expect(circumstances.notice, MissingFieldNoticeDto.documentOnly);
      expect(address.maxLength, isNull);
      expect(address.notice, MissingFieldNoticeDto.unknown);
    },
  );

  test('GET новой ссылки на файл документа', () async {
    when(() => restClient.get<FileLinkDto>(any(), parser: any(named: 'parser')))
        .thenAnswer((invocation) async {
          final parser =
              invocation.namedArguments[#parser] as DataParser<FileLinkDto>;

          return parser.parse({
            'url': 'https://files.test/b.docx?sig=2',
            'expires_at': '2026-09-29T10:15:00Z',
            'file_name': 'Жалоба.docx',
          });
        });

    final link = await dataSource.fileLink('doc-1');

    expect(link.url, 'https://files.test/b.docx?sig=2');
    verify(
      () => restClient.get<FileLinkDto>(
        '/api/v1/documents/doc-1/file',
        parser: any(named: 'parser'),
      ),
    ).called(1);
  });
}
