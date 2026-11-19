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
          addressee: item.addressee,
          purpose: item.purpose,
          howToSubmit: item.howToSubmit,
          responseTerm: item.responseTerm,
          whenToSubmit: item.whenToSubmit,
        ),
    ],
    groups: groups
        ?.map(
          (group) => CatalogGroup(
            code: group.code,
            title: group.title,
            templateIds: group.templateIds,
          ),
        )
        .toList(),
  );
}
