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
  late FixedClock clock;

  final now = DateTime.utc(2026, 9, 25, 12);

  final cacheKey = ReferenceStorageKey.catalog.key;
  final serverCatalog = CatalogResponse.fromJson(catalogJson);

  setUpAll(() => registerFallbackValue(StackTrace.empty));

  setUp(() {
    remote = _MockRemoteDataSource();
    storage = MemoryLocalStorage();
    logger = MockLogger();
    clock = FixedClock(now);
  });

  CatalogRepositoryImpl repository() => CatalogRepositoryImpl(
    remoteDataSource: remote,
    localDataSource: CatalogLocalDataSourceImpl(
      localStorage: storage,
      logger: logger,
    ),
    clock: clock,
  );

  /// Кэш прошлой версии — только с одним документом.
  const oldCatalog = <String, dynamic>{
    'version': 'v0',
    'items': [
      {'id': 'req_ip_status_info', 'title': 'Запрос', 'has_template': true},
    ],
  };

  /// [oldCatalog] в кэше, полученный [age] назад.
  String cachedCatalog({Duration age = Duration.zero}) =>
      cacheEnvelope(oldCatalog, fetchedAt: now.subtract(age));

  Map<String, dynamic> stored() =>
      jsonDecode(storage.values[cacheKey]! as String) as Map<String, dynamic>;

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
        category: 'complaints',
        addressee: CatalogAddressee.osp,
        purpose: 'Зачем: Жалоба начальнику ОСП',
        howToSubmit: 'Лично или почтой',
        whenToSubmit: 'Если на ходатайства нет ответа',
      ),
    );
    expect(catalog['req_unknown'], isNull);
    expect(stored()['value'], containsPair('version', 'v1'));
  });

  test(
    'кэш старше суток — с сервера: переименования и шаблоны доходят',
    () async {
      storage.values[cacheKey] = cachedCatalog(age: const Duration(hours: 25));
      when(remote.get).thenAnswer((_) async => serverCatalog);

      final catalog = await repository().get(ensureIds: {'req_ip_status_info'});

      expect(catalog.version, 'v1');
      expect(
        catalog['req_ip_status_info']?.title,
        'Запрос о ходе исполнительного производства',
      );
      expect(stored()['fetched_at'], now.toIso8601String());
    },
  );

  test(
    'кэш протух, сервер не ответил — старый кэш, если id в нём есть',
    () async {
      storage.values[cacheKey] = cachedCatalog(age: const Duration(days: 3));
      when(remote.get).thenThrow(const NoConnectionFailure());

      final catalog = await repository().get(ensureIds: {'req_ip_status_info'});

      expect(catalog.version, 'v0');
    },
  );

  test('в кэше есть все нужные id — сервер не трогаем', () async {
    storage.values[cacheKey] = cachedCatalog();

    final catalog = await repository().get(ensureIds: {'req_ip_status_info'});

    expect(catalog.version, 'v0');
    verifyNever(remote.get);
  });

  test('кэш до AG-0019 без category — читается, а не стирается', () async {
    storage.values[cacheKey] = cachedCatalog();

    final catalog = await repository().get();

    expect(catalog['req_ip_status_info']?.category, isNull);
    expect(catalog['req_ip_status_info']?.purpose, isNull);
    expect(storage.values[cacheKey], cachedCatalog());
    verifyNever(remote.get);
  });

  group('requireGroups — каталог S4.5a (D60)', () {
    test('кэш до AG-0020 без groups — с сервера, кэш перезаписан', () async {
      storage.values[cacheKey] = cachedCatalog();
      when(remote.get).thenAnswer((_) async => serverCatalog);

      final catalog = await repository().get(requireGroups: true);

      expect(catalog.version, 'v1');
      expect(catalog.groups, hasLength(2));
      expect(
        catalog.groups?.first,
        CatalogGroup(
          code: 'base_petitions',
          title: 'Базовый алгоритм — ходатайства',
          templateIds: const ['pet_travel_ban', 'req_ip_status_info'],
        ),
      );
      expect(stored()['value'], contains('groups'));
    });

    test('кэш без groups, сети нет — ошибка наверх', () async {
      storage.values[cacheKey] = cachedCatalog();
      when(remote.get).thenThrow(const NoConnectionFailure());

      await expectLater(
        repository().get(requireGroups: true),
        throwsA(isA<NoConnectionFailure>()),
      );
    });

    test('кэш с groups протух, сети нет — кэш', () async {
      storage.values[cacheKey] = cacheEnvelope(
        catalogJson,
        fetchedAt: now.subtract(const Duration(days: 3)),
      );
      when(remote.get).thenThrow(const NoConnectionFailure());

      final catalog = await repository().get(requireGroups: true);

      expect(catalog.version, 'v1');
      expect(catalog.groups, hasLength(2));
    });

    test('свежий кэш с groups — сервер не трогаем', () async {
      storage.values[cacheKey] = cacheEnvelope(catalogJson, fetchedAt: now);

      final catalog = await repository().get(requireGroups: true);

      expect(catalog.groups, isNotNull);
      verifyNever(remote.get);
    });

    test('без requireGroups кэш без groups годится — S8 как раньше', () async {
      storage.values[cacheKey] = cachedCatalog();

      final catalog = await repository().get();

      expect(catalog.groups, isNull);
      verifyNever(remote.get);
    });
  });

  test('паспорт S9 из ответа сервера — в кэше и в документе (D61)', () async {
    when(remote.get).thenAnswer((_) async => serverCatalog);

    final catalog = await repository().get();
    final cachedItems = (stored()['value'] as Map<String, dynamic>)['items'];
    final item = catalog['complaint_osp_head'];

    expect(item?.purpose, 'Зачем: Жалоба начальнику ОСП');
    expect(item?.howToSubmit, 'Лично или почтой');
    expect(item?.responseTerm, isNull);
    expect(item?.whenToSubmit, 'Если на ходатайства нет ответа');
    expect(
      cachedItems,
      contains(
        containsPair('when_to_submit', 'Если на ходатайства нет ответа'),
      ),
    );
  });

  test('category из ответа сервера — в кэше и в документе', () async {
    when(remote.get).thenAnswer((_) async => serverCatalog);

    final catalog = await repository().get();
    final cachedItems = (stored()['value'] as Map<String, dynamic>)['items'];

    expect(catalog['pet_travel_ban']?.category, 'base_petitions');
    expect(cachedItems, contains(containsPair('category', 'complaints')));
  });

  test('в кэше нет нужного id — с сервера, кэш перезаписан', () async {
    storage.values[cacheKey] = cachedCatalog();
    when(remote.get).thenAnswer((_) async => serverCatalog);

    final catalog = await repository().get(
      ensureIds: {'req_ip_status_info', 'pet_travel_ban'},
    );

    expect(catalog.version, 'v1');
    expect(catalog['pet_travel_ban']?.title, 'Ходатайство о запрете выезда');
    expect(stored()['value'], containsPair('version', 'v1'));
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
