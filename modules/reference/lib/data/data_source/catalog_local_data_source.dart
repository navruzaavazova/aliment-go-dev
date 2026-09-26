import 'package:common_base/storage.dart';
import 'package:reference/data/dto/catalog_response.dart';
import 'package:reference/data/storage/json_cache.dart';
import 'package:reference/data/storage/reference_storage_key.dart';

/// Кэш каталога документов.
abstract interface class CatalogLocalDataSource {
  /// Закэшированный каталог и время получения; нет или битый — `null`.
  Future<CacheEntry<CatalogResponse>?> read();

  Future<void> write(CatalogResponse value, {required DateTime fetchedAt});
}

class CatalogLocalDataSourceImpl extends JsonCache<CatalogResponse>
    implements CatalogLocalDataSource {
  const CatalogLocalDataSourceImpl({
    required super.localStorage,
    required super.logger,
  });

  @override
  StorageKey get key => ReferenceStorageKey.catalog;

  @override
  String get name => 'каталога';

  @override
  CatalogResponse decode(Map<String, dynamic> json) =>
      CatalogResponse.fromJson(json);

  @override
  Map<String, dynamic> encode(CatalogResponse value) => value.toJson();
}
