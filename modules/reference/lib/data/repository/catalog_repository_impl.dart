import 'package:reference/data/data_source/catalog_local_data_source.dart';
import 'package:reference/data/data_source/catalog_remote_data_source.dart';
import 'package:reference/data/mapper/catalog_mapper.dart';
import 'package:reference/domain/entities/catalog.dart';
import 'package:reference/domain/repository_interfaces/catalog_repository.dart';

/// Каталог: кэш, если в нём есть всё нужное, иначе сервер с перезаписью
/// кэша. Ключ кэша — `version` из тела ответа (AG-0015).
class CatalogRepositoryImpl implements CatalogRepository {
  const CatalogRepositoryImpl({
    required this._remoteDataSource,
    required this._localDataSource,
  });

  final CatalogRemoteDataSource _remoteDataSource;
  final CatalogLocalDataSource _localDataSource;

  @override
  Future<Catalog> get({Set<String> ensureIds = const {}}) async {
    final cached = (await _localDataSource.read())?.toEntity();
    if (cached != null && cached.containsAll(ensureIds)) return cached;

    final catalog = await _remoteDataSource.get();
    await _localDataSource.write(catalog);

    return catalog.toEntity();
  }
}
