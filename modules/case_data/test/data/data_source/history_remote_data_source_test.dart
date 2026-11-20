import 'package:case_data/data/data_source/history_remote_data_source.dart';
import 'package:case_data/data/dto/case_event_page_response.dart';
import 'package:case_data/data/dto/documents_prepared_request.dart';
import 'package:case_data/data/history_urls.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';

class _MockRestClient extends Mock implements RestClientService {}

void main() {
  late _MockRestClient restClient;
  late HistoryRemoteDataSourceImpl dataSource;

  setUp(() {
    restClient = _MockRestClient();
    dataSource = HistoryRemoteDataSourceImpl(restClient: restClient);
    when(
      () => restClient.get<CaseEventPageResponse>(
        any(),
        params: any(named: 'params'),
        parser: any(named: 'parser'),
      ),
    ).thenAnswer((invocation) async {
      final parser =
          invocation.namedArguments[#parser]
              as DataParser<CaseEventPageResponse>;

      return parser.parse(const {
        'items': [
          {'id': 'ev-1', 'kind': 'case_created', 'at': '2026-10-10T08:00:00Z'},
        ],
        'next_cursor': 'page2',
      });
    });
  });

  test('первая страница — без курсора', () async {
    final page = await dataSource.getEvents(caseId: 'case-1');

    expect((page.items.single! as Map<String, dynamic>)['id'], 'ev-1');
    expect(page.nextCursor, 'page2');
    verify(
      () => restClient.get<CaseEventPageResponse>(
        '/api/v1/cases/case-1/events',
        params: <String, dynamic>{},
        parser: any(named: 'parser'),
      ),
    ).called(1);
    expect(HistoryUrls.events('case-1'), '/api/v1/cases/case-1/events');
  });

  test('следующая — с курсором', () async {
    await dataSource.getEvents(caseId: 'case-1', cursor: 'page2');

    verify(
      () => restClient.get<CaseEventPageResponse>(
        HistoryUrls.events('case-1'),
        params: <String, dynamic>{'cursor': 'page2'},
        parser: any(named: 'parser'),
      ),
    ).called(1);
  });

  test('markDocumentsPrepared — POST с телом по контракту', () async {
    when(() => restClient.post<Object?>(any(), body: any(named: 'body')))
        .thenAnswer((_) async => null);

    await dataSource.markDocumentsPrepared(
      caseId: 'case-1',
      request: DocumentsPreparedRequest(
        templateIds: const ['req_a', 'complaint_b'],
        action: DocumentsPreparedRequest.download,
        localDate: DateTime(2026, 11, 19, 23, 50),
      ),
    );

    verify(
      () => restClient.post<Object?>(
        '/api/v1/cases/case-1/prepared-documents',
        body: <String, dynamic>{
          'template_ids': ['req_a', 'complaint_b'],
          'action': 'download',
          'local_date': '2026-11-19',
        },
      ),
    ).called(1);
    expect(
      HistoryUrls.preparedDocuments('case-1'),
      '/api/v1/cases/case-1/prepared-documents',
    );
  });
}
