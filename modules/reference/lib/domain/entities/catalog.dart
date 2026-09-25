import 'package:equatable/equatable.dart';

/// Каталог документов (`Catalog` контракта): модель возвращает только
/// `template_id` (D8), название строки документа на S8 берётся отсюда.
/// Содержание — клиента 🔒, ПДн нет.
class Catalog extends Equatable {
  Catalog({required this.version, required List<CatalogItem> items})
    : items = List.unmodifiable(items);

  /// Версия каталога на сервере — ключ кэша на устройстве.
  final String version;

  final List<CatalogItem> items;

  /// Документ по `template_id`; `null` — в этой версии каталога его нет.
  /// Перебор, а не индекс: документов — десятки.
  CatalogItem? operator [](String id) {
    for (final item in items) {
      if (item.id == id) return item;
    }

    return null;
  }

  /// В каталоге есть все [ids].
  bool containsAll(Iterable<String> ids) => ids.every((id) => this[id] != null);

  @override
  List<Object?> get props => [version, items];
}

/// Документ каталога — то, что нужно строке документа на S8.
class CatalogItem extends Equatable {
  const CatalogItem({
    required this.id,
    required this.title,
    required this.hasTemplate,
  });

  /// `template_id` — `req_`, `pet_`, `complaint_`, `claim_`, `notice_` (D18).
  final String id;

  final String title;

  /// `false` — шаблона ещё нет: строка без статуса и без перехода на S9 (D21).
  final bool hasTemplate;

  @override
  List<Object?> get props => [id, title, hasTemplate];
}
