import 'package:core_contracts/core_contracts.dart';
import 'package:reference/data/data_source/catalog_local_data_source.dart';
import 'package:reference/data/data_source/catalog_remote_data_source.dart';
import 'package:reference/data/mapper/catalog_mapper.dart';
import 'package:reference/domain/entities/catalog.dart';
import 'package:reference/domain/repository_interfaces/catalog_repository.dart';

/// Каталог: свежий кэш, если в нём есть всё нужное, иначе сервер
/// с перезаписью кэша (AG-0015).
///
/// Кэш живёт `CacheEntry.ttl`, пока не сверяется с `/meta` (D54): протух —
/// перезапрос, иначе переименование или появившийся шаблон не дошли бы
/// до устройства. Сервер не ответил — старый кэш, если в нём есть все
/// `ensureIds`; нет какого-то id — ошибка наверх: без него строку не собрать.
class CatalogRepositoryImpl implements CatalogRepository {
  const CatalogRepositoryImpl({
    required this._remoteDataSource,
    required this._localDataSource,
    required this._clock,
  });

  final CatalogRemoteDataSource _remoteDataSource;
  final CatalogLocalDataSource _localDataSource;
  final AppClock _clock;

  @override
  Future<Catalog> get({Set<String> ensureIds = const {}}) async {
    final now = _clock.now();
    final entry = await _localDataSource.read();
    final cached = entry?.value.toEntity();
    final isComplete = cached != null && cached.containsAll(ensureIds);
    if (isComplete && (entry?.isFreshAt(now) ?? false)) return cached;

    try {
      final catalog = await _remoteDataSource.get();
      await _localDataSource.write(catalog, fetchedAt: now);

      return catalog.toEntity();
    } on AppFailure {
      if (!isComplete) rethrow;

      return cached;
    }
  }
}
