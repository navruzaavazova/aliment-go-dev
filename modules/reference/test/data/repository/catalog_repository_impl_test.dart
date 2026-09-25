import 'dart:convert';

import 'package:common_base/storage.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:reference/data/data_source/catalog_local_data_source.dart';
import 'package:reference/data/data_source/catalog_remote_data_source.dart';
import 'package:reference/data/dto/catalog_response.dart';
import 'package:reference/data/repository/catalog_repository_impl.dart';
import 'package:reference/data/storage/reference_storage_key.dart';
import 'package:reference/domain/entities/catalog.dart';

import '../../support/catalog_fixture.dart';
import '../../support/memory_storage.dart';

class _MockRemoteDataSource extends Mock implements CatalogRemoteDataSource {}

class _FailingLocalStorage extends MemoryLocalStorage {
  @override
  Future<void> setString(StorageKey key, String value) async =>
      throw Exception('disk full');
}

void main() {
  late _MockRemoteDataSource remote;
  late MemoryLocalStorage storage;
  late MockLogger logger;

  final cacheKey = ReferenceStorageKey.catalog.key;
  final serverCatalog = CatalogResponse.fromJson(catalogJson);

  setUpAll(() => registerFallbackValue(StackTrace.empty));

  setUp(() {
    remote = _MockRemoteDataSource();
    storage = MemoryLocalStorage();
    logger = MockLogger();
  });

  CatalogRepositoryImpl repository() => CatalogRepositoryImpl(
    remoteDataSource: remote,
    localDataSource: CatalogLocalDataSourceImpl(
      localStorage: storage,
      logger: logger,
    ),
  );

  /// Кэш прошлой версии — только с одним документом.
  String cachedCatalog() => jsonEncode({
    'version': 'v0',
    'items': [
      {'id': 'req_ip_status_info', 'title': 'Запрос', 'has_template': true},
    ],
  });

  test('кэша нет — с сервера, каталог лёг в кэш', () async {
    when(remote.get).thenAnswer((_) async => serverCatalog);

    final catalog = await repository().get();

    expect(catalog.version, 'v1');
    expect(
      catalog['complaint_osp_head'],
      const CatalogItem(
        id: 'complaint_osp_head',
        title: 'Жалоба начальнику ОСП',
        hasTemplate: false,
      ),
    );
    expect(catalog['req_unknown'], isNull);
    expect(
      jsonDecode(storage.values[cacheKey]! as String),
      containsPair('version', 'v1'),
    );
  });

  test('в кэше есть все нужные id — сервер не трогаем', () async {
    storage.values[cacheKey] = cachedCatalog();

    final catalog = await repository().get(ensureIds: {'req_ip_status_info'});

    expect(catalog.version, 'v0');
    verifyNever(remote.get);
  });

  test('в кэше нет нужного id — с сервера, кэш перезаписан', () async {
    storage.values[cacheKey] = cachedCatalog();
    when(remote.get).thenAnswer((_) async => serverCatalog);

    final catalog = await repository().get(
      ensureIds: {'req_ip_status_info', 'pet_travel_ban'},
    );

    expect(catalog.version, 'v1');
    expect(catalog['pet_travel_ban']?.title, 'Ходатайство о запрете выезда');
    expect(
      jsonDecode(storage.values[cacheKey]! as String),
      containsPair('version', 'v1'),
    );
  });

  test('id нет и на сервере — каталог отдан, без ошибки', () async {
    when(remote.get).thenAnswer((_) async => serverCatalog);

    final catalog = await repository().get(ensureIds: {'req_unknown'});

    expect(catalog.version, 'v1');
    expect(catalog.containsAll({'req_unknown'}), isFalse);
  });

  test('битый кэш — стёрт, каталог с сервера, в лог', () async {
    storage.values[cacheKey] = '{"version": 1';
    when(remote.get).thenAnswer((_) async => serverCatalog);

    expect((await repository().get()).version, 'v1');
    verify(
      () => logger.error(
        any(),
        any(),
        message: 'Кэш каталога не разобран — стираем',
      ),
    ).called(1);
  });

  test('сеть упала — ошибка наверх, кэш не тронут', () async {
    storage.values[cacheKey] = cachedCatalog();
    when(remote.get).thenThrow(const NoConnectionFailure());

    await expectLater(
      repository().get(ensureIds: {'pet_travel_ban'}),
      throwsA(isA<NoConnectionFailure>()),
    );
    expect(storage.values[cacheKey], cachedCatalog());
  });

  test('кэш не записался — каталог всё равно отдан, в лог', () async {
    storage = _FailingLocalStorage();
    when(remote.get).thenAnswer((_) async => serverCatalog);

    expect((await repository().get()).version, 'v1');
    verify(() => logger.error(any(), any(), message: 'Кэш каталога не записан'))
        .called(1);
  });
}
