import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

/// Каталог документов (`Catalog` контракта): модель возвращает только
/// `template_id` (D8), название строки документа на S8 берётся отсюда.
/// Содержание — клиента 🔒, ПДн нет.
class Catalog extends Equatable {
  Catalog({
    required this.version,
    required List<CatalogItem> items,
    List<CatalogGroup>? groups,
  }) : items = List.unmodifiable(items),
       groups = groups == null ? null : List.unmodifiable(groups);

  /// Версия каталога на сервере — ключ кэша на устройстве.
  final String version;

  final List<CatalogItem> items;

  /// Разделы каталога клиента для выбора документа подачи S4.5a (D60):
  /// порядок клиента, один документ может стоять в нескольких группах.
  /// `null` — кэш до AG-0020: для S4.5a непригоден, S8 он не мешает.
  final List<CatalogGroup>? groups;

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
  List<Object?> get props => [version, items, groups];
}

/// Раздел каталога клиента 🔒 (`CatalogGroup`, D60): заголовок и документы
/// в порядке клиента. Название — данные клиента, не ARB.
class CatalogGroup extends Equatable {
  CatalogGroup({
    required this.code,
    required this.title,
    required List<String> templateIds,
  }) : templateIds = List.unmodifiable(templateIds);

  /// Код группы — формат, латиница `snake_case`.
  final String code;

  final String title;

  /// `template_id` группы в порядке клиента.
  final List<String> templateIds;

  @override
  List<Object?> get props => [code, title, templateIds];
}

/// Документ каталога — то, что нужно строке документа на S8, выбору
/// документа подачи на S4.5 и паспорту документа на S9.
class CatalogItem extends Equatable {
  const CatalogItem({
    required this.id,
    required this.title,
    required this.hasTemplate,
    this.category,
    this.addressee,
    this.purpose,
    this.howToSubmit,
    this.responseTerm,
    this.whenToSubmit,
  });

  /// `template_id` — `req_`, `pet_`, `complaint_`, `claim_`, `notice_` (D18).
  final String id;

  final String title;

  /// `false` — шаблона ещё нет: строка без статуса, S9 — «шаблон готовится»
  /// без рендера (D21, D61).
  final bool hasTemplate;

  /// Группа каталога (`base_petitions`, `koap_5_35_1`…) — формат каталога,
  /// не юридическое содержание. По ней форма подачи решает, делить ли отказ
  /// на два вида (D59). `null` — кэш до AG-0019 или каталог без кода.
  final String? category;

  /// Кому подаётся документ — по нему S8 выбирает подсказку о подаче: суд
  /// или ОСП (AG-0044). `null` — кэш до AG-0044: подсказка ОСП.
  final CatalogAddressee? addressee;

  /// Паспорт документа на S9 (D61) — тексты клиента 🔒, не ARB. `null` —
  /// строки паспорта нет: кэш до AG-0021 или у документа строки нет.
  ///
  /// «Зачем».
  final String? purpose;

  /// «Как подать» — только лично и почтой.
  final String? howToSubmit;

  /// «Срок ответа» — готовый текст бейджа («13 рабочих дней»).
  final String? responseTerm;

  /// «Когда подавать» — вместо срока ответа на S9-wait.
  final String? whenToSubmit;

  @override
  List<Object?> get props => [
    id,
    title,
    hasTemplate,
    category,
    addressee,
    purpose,
    howToSubmit,
    responseTerm,
    whenToSubmit,
  ];
}

/// Адресат документа каталога (`Addressee` в `contract/catalog_item.schema.json`) —
/// формат каталога, не юридическое содержание.
enum CatalogAddressee {
  @JsonValue('osp')
  osp,

  @JsonValue('ufssp')
  ufssp,

  @JsonValue('fssp')
  fssp,

  @JsonValue('prosecutor')
  prosecutor,

  @JsonValue('court')
  court,

  @JsonValue('fns')
  fns,

  @JsonValue('other')
  other,

  /// Значение вне перечня этой версии: разбор не падает (D15), подсказка
  /// о подаче — как у ОСП.
  unknown,
}
