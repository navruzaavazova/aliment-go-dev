import 'package:network/network.dart';
import 'package:reference/data/dto/catalog_response.dart';
import 'package:reference/data/reference_urls.dart';

/// Remote-вызов каталога документов. Ошибки — `AppFailure` из
/// `NetworkErrorHandler` (D42).
abstract interface class CatalogRemoteDataSource {
  /// `GET` [ReferenceUrls.catalog] — каталог целиком.
  Future<CatalogResponse> get();
}

class CatalogRemoteDataSourceImpl implements CatalogRemoteDataSource {
  const CatalogRemoteDataSourceImpl({required this._restClient});

  final RestClientService _restClient;

  static const _catalog = ObjectParser(CatalogResponse.fromJson);

  @override
  Future<CatalogResponse> get() =>
      _restClient.get(ReferenceUrls.catalog, parser: _catalog);
}
