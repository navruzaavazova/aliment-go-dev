import 'package:json_annotation/json_annotation.dart';

part 'catalog_response.g.dart';

/// Ответ `GET /catalog` — схема `Catalog`. Он же — формат кэша на устройстве,
/// поэтому с `toJson`.
@JsonSerializable(explicitToJson: true)
class CatalogResponse {
  const CatalogResponse({
    required this.version,
    required this.items,
    this.groups,
  });

  factory CatalogResponse.fromJson(Map<String, dynamic> json) =>
      _$CatalogResponseFromJson(json);

  final String version;
  final List<CatalogItemDto> items;

  /// В схеме обязательное, здесь nullable: кэш каталога, записанный до
  /// AG-0020, групп не знает и должен читаться, а не стираться — S8 на нём
  /// работает, S4.5a перезапрашивает (D60).
  final List<CatalogGroupDto>? groups;

  Map<String, dynamic> toJson() => _$CatalogResponseToJson(this);
}

/// Схема `CatalogGroup` — раздел каталога клиента для S4.5a.
@JsonSerializable(fieldRename: FieldRename.snake)
class CatalogGroupDto {
  const CatalogGroupDto({
    required this.code,
    required this.title,
    required this.templateIds,
  });

  factory CatalogGroupDto.fromJson(Map<String, dynamic> json) =>
      _$CatalogGroupDtoFromJson(json);

  final String code;
  final String title;
  final List<String> templateIds;

  Map<String, dynamic> toJson() => _$CatalogGroupDtoToJson(this);
}

/// Схема `CatalogItem` — только то, что показывают S8, выбор документа
/// подачи S4.5 и паспорт документа S9: название, категория, есть ли шаблон
/// и тексты паспорта. Адресаты, условия и поля шаблона — для рендера
/// на бэкенде.
@JsonSerializable(fieldRename: FieldRename.snake)
class CatalogItemDto {
  const CatalogItemDto({
    required this.id,
    required this.title,
    required this.hasTemplate,
    this.category,
    this.purpose,
    this.howToSubmit,
    this.responseTerm,
    this.whenToSubmit,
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

  /// Паспорт S9 (D61). `purpose` и `how_to_submit` в схеме обязательные,
  /// здесь nullable, как [category]: кэш до AG-0021 их не знает.
  final String? purpose;
  final String? howToSubmit;
  final String? responseTerm;
  final String? whenToSubmit;

  Map<String, dynamic> toJson() => _$CatalogItemDtoToJson(this);
}
