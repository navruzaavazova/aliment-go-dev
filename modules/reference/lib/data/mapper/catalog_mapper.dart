import 'package:reference/data/dto/catalog_response.dart';
import 'package:reference/domain/entities/catalog.dart';

/// `CatalogResponse` → [Catalog].
extension CatalogMapper on CatalogResponse {
  Catalog toEntity() => Catalog(
    version: version,
    items: [
      for (final item in items)
        CatalogItem(
          id: item.id,
          title: item.title,
          hasTemplate: item.hasTemplate,
          category: item.category,
        ),
    ],
  );
}
