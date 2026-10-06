part of 'document_picker_bloc.dart';

enum DocumentPickerStatus {
  loading,
  loaded,

  /// Нет сети, кэша каталога с группами нет.
  offline,

  /// Сервер ответил ошибкой.
  failed,
}

class DocumentPickerState extends Equatable {
  const DocumentPickerState({
    this.status = DocumentPickerStatus.loading,
    this.catalog,
    this.query = '',
    this.visible = const [],
  });

  final DocumentPickerStatus status;

  /// Все группы каталога; `null` — не загружен.
  final CatalogSections? catalog;

  /// Текст поиска как введён.
  final String query;

  /// Группы под [query]: без запроса — все, дубль в каждой своей группе;
  /// с запросом — только совпадения, дубль один раз.
  final List<CatalogSection> visible;

  /// «Каталог · N документов» — уникальные документы групп.
  int get count => catalog?.count ?? 0;

  @override
  List<Object?> get props => [status, catalog, query, visible];
}
