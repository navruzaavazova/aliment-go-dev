import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';
import 'package:reference/data/data_source/catalog_remote_data_source.dart';
import 'package:reference/data/dto/catalog_response.dart';
import 'package:reference/data/reference_urls.dart';
import 'package:reference/domain/entities/catalog.dart';

import '../../support/catalog_fixture.dart';

class _MockRestClient extends Mock implements RestClientService {}

void main() {
  late _MockRestClient restClient;
  late CatalogRemoteDataSourceImpl dataSource;

  setUp(() {
    restClient = _MockRestClient();
    dataSource = CatalogRemoteDataSourceImpl(restClient: restClient);
  });

  When<Future<CatalogResponse>> whenGet() => when(
    () => restClient.get<CatalogResponse>(any(), parser: any(named: 'parser')),
  );

  test('GET /catalog — разобраны id, название, has_template, category и паспорт S9', () async {
    whenGet().thenAnswer((invocation) async {
      final parser =
          invocation.namedArguments[#parser] as DataParser<CatalogResponse>;

      return parser.parse(catalogJson);
    });

    final catalog = await dataSource.get();

    expect(catalog.version, 'v1');
    expect(catalog.items.map((i) => i.id), [
      'req_ip_status_info',
      'pet_travel_ban',
      'complaint_osp_head',
    ]);
    expect(catalog.items.last.hasTemplate, isFalse);
    expect(catalog.items.last.category, 'complaints');
    expect(catalog.items.last.addressee, CatalogAddressee.osp);
    expect(catalog.items.last.purpose, 'Зачем: Жалоба начальнику ОСП');
    expect(catalog.items.last.howToSubmit, 'Лично или почтой');
    expect(catalog.items.last.responseTerm, isNull);
    expect(catalog.items.last.whenToSubmit, 'Если на ходатайства нет ответа');
    expect(catalog.items.first.responseTerm, '16 рабочих дней');
    expect(catalog.items.first.toJson().keys, [
      'id',
      'title',
      'has_template',
      'category',
      'addressee',
      'purpose',
      'how_to_submit',
      'response_term',
      'when_to_submit',
    ]);
    expect(catalog.groups?.map((g) => g.code), [
      'base_petitions',
      'complaints',
    ]);
    expect(catalog.groups?.last.templateIds, [
      'complaint_osp_head',
      'pet_travel_ban',
    ]);
    verify(
      () => restClient.get<CatalogResponse>(
        ReferenceUrls.catalog,
        parser: any(named: 'parser'),
      ),
    ).called(1);
    expect(ReferenceUrls.catalog, '/api/v1/catalog');
  });

  test('ответ без groups — разобран, groups null', () async {
    whenGet().thenAnswer((invocation) async {
      final parser =
          invocation.namedArguments[#parser] as DataParser<CatalogResponse>;

      return parser.parse({...catalogJson}..remove('groups'));
    });

    final catalog = await dataSource.get();

    expect(catalog.items, hasLength(3));
    expect(catalog.groups, isNull);
  });

  test('ошибка сети пробрасывается как есть', () {
    whenGet().thenThrow(const NoConnectionFailure());

    expect(dataSource.get, throwsA(isA<NoConnectionFailure>()));
  });
}
