import 'package:json_annotation/json_annotation.dart';

part 'catalog_response.g.dart';

/// Ответ `GET /catalog` — схема `Catalog`. Он же — формат кэша на устройстве,
/// поэтому с `toJson`.
@JsonSerializable(explicitToJson: true)
class CatalogResponse {
  const CatalogResponse({required this.version, required this.items});

  factory CatalogResponse.fromJson(Map<String, dynamic> json) =>
      _$CatalogResponseFromJson(json);

  final String version;
  final List<CatalogItemDto> items;

  Map<String, dynamic> toJson() => _$CatalogResponseToJson(this);
}

/// Схема `CatalogItem` — только то, что показывают S8 и выбор документа
/// подачи S4.5: название, категория и есть ли шаблон. Адресаты, условия
/// и поля шаблона — для рендера на бэкенде.
@JsonSerializable(fieldRename: FieldRename.snake)
class CatalogItemDto {
  const CatalogItemDto({
    required this.id,
    required this.title,
    required this.hasTemplate,
    this.category,
  });

  factory CatalogItemDto.fromJson(Map<String, dynamic> json) =>
      _$CatalogItemDtoFromJson(json);

  final String id;
  final String title;
  final bool hasTemplate;

  /// В схеме обязательное, здесь nullable: кэш каталога, записанный до
  /// AG-0019, поля не знает и должен читаться, а не стираться — иначе
  /// офлайн без кэша выбор документа подачи не откроется.
  final String? category;

  Map<String, dynamic> toJson() => _$CatalogItemDtoToJson(this);
}
