import 'package:equatable/equatable.dart';
import 'package:reference/reference.dart';

/// Каталог S4.5a по группам клиента и поиск по нему (D60).
///
/// Порядок групп и документов в них — клиентский, из `groups` каталога.
/// Документ вне групп не показывается и в [count] не входит: свою группу
/// «Прочее» не придумываем. Id группы, которого нет в `items`, пропускается,
/// группа без единого документа — тоже.
class CatalogSections extends Equatable {
  CatalogSections(List<CatalogSection> sections)
    : sections = List.unmodifiable(sections);

  /// Группы [catalog]; `groups == null` (кэш до AG-0020) — секций нет:
  /// такой каталог отсекает загрузка выше.
  factory CatalogSections.from(Catalog catalog) => CatalogSections([
    for (final group in catalog.groups ?? const <CatalogGroup>[])
      if (_itemsOf(group, catalog) case final items when items.isNotEmpty)
        CatalogSection(title: group.title, items: items),
  ]);

  /// Все группы, дубль — в каждой своей.
  final List<CatalogSection> sections;

  /// Уникальные документы во всех группах — «Каталог · N документов».
  int get count =>
      {for (final section in sections) ...section.items.map((item) => item.id)}
          .length;

  /// Секции с документами, в названии которых есть [query]: без регистра,
  /// «ё» = «е», пробелы по краям не считаются. Пустые секции скрыты, дубль —
  /// только в первой по порядку. Пустой запрос — все секции, дубли во всех.
  List<CatalogSection> filter(String query) {
    final needle = _normalize(query.trim());
    if (needle.isEmpty) return sections;

    final seen = <String>{};

    return [
      for (final section in sections)
        if (section.items
                .where(
                  (item) =>
                      _normalize(item.title).contains(needle) &&
                      seen.add(item.id),
                )
                .toList()
            case final items when items.isNotEmpty)
          CatalogSection(title: section.title, items: items),
    ];
  }

  @override
  List<Object?> get props => [sections];

  static List<CatalogItem> _itemsOf(CatalogGroup group, Catalog catalog) => [
    for (final id in group.templateIds) ?catalog[id],
  ];

  static String _normalize(String text) =>
      text.toLowerCase().replaceAll('ё', 'е');
}

/// Группа каталога на экране: заголовок клиента и документы.
class CatalogSection extends Equatable {
  CatalogSection({required this.title, required List<CatalogItem> items})
    : items = List.unmodifiable(items);

  final String title;
  final List<CatalogItem> items;

  @override
  List<Object?> get props => [title, items];
}
