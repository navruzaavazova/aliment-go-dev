// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'catalog_response.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CatalogResponse _$CatalogResponseFromJson(Map<String, dynamic> json) =>
    CatalogResponse(
      version: json['version'] as String,
      items: (json['items'] as List<dynamic>)
          .map((e) => CatalogItemDto.fromJson(e as Map<String, dynamic>))
          .toList(),
      groups: (json['groups'] as List<dynamic>?)
          ?.map((e) => CatalogGroupDto.fromJson(e as Map<String, dynamic>))
          .toList(),
    );

Map<String, dynamic> _$CatalogResponseToJson(CatalogResponse instance) =>
    <String, dynamic>{
      'version': instance.version,
      'items': instance.items.map((e) => e.toJson()).toList(),
      'groups': instance.groups?.map((e) => e.toJson()).toList(),
    };

CatalogGroupDto _$CatalogGroupDtoFromJson(Map<String, dynamic> json) =>
    CatalogGroupDto(
      code: json['code'] as String,
      title: json['title'] as String,
      templateIds: (json['template_ids'] as List<dynamic>)
          .map((e) => e as String)
          .toList(),
    );

Map<String, dynamic> _$CatalogGroupDtoToJson(CatalogGroupDto instance) =>
    <String, dynamic>{
      'code': instance.code,
      'title': instance.title,
      'template_ids': instance.templateIds,
    };

CatalogItemDto _$CatalogItemDtoFromJson(Map<String, dynamic> json) =>
    CatalogItemDto(
      id: json['id'] as String,
      title: json['title'] as String,
      hasTemplate: json['has_template'] as bool,
      category: json['category'] as String?,
    );

Map<String, dynamic> _$CatalogItemDtoToJson(CatalogItemDto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'title': instance.title,
      'has_template': instance.hasTemplate,
      'category': instance.category,
    };
