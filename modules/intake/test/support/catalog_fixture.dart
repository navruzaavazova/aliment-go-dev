import 'package:intake/domain/catalog_sections.dart';
import 'package:reference/reference.dart';

/// Документы каталога для тестов подач: названия — наши заглушки, коды
/// категорий 5.35.1 КоАП и 157 УК — как в моке Mockoon (D59).
abstract final class CatalogFixture {
  static const CatalogItem calc = CatalogItem(
    id: 'pet_debt_calc',
    title: 'Ходатайство о расчёте задолженности',
    hasTemplate: true,
    category: 'base_petitions',
  );

  static const CatalogItem complaint = CatalogItem(
    id: 'complaint_osp_head',
    title: 'Жалоба начальнику ОСП',
    hasTemplate: false,
    category: 'complaints',
  );

  static const CatalogItem koap = CatalogItem(
    id: 'req_koap_5_35_1',
    title:
        'Заявление о привлечении к административной ответственности '
        '(5.35.1 КоАП)',
    hasTemplate: true,
    category: 'koap_5_35_1',
  );

  static const CatalogItem uk = CatalogItem(
    id: 'req_uk_157',
    title: 'Заявление о возбуждении уголовного дела (157 УК)',
    hasTemplate: true,
    category: 'uk_157',
  );

  static final Catalog catalog = Catalog(
    version: 'v-test',
    items: const <CatalogItem>[calc, complaint, koap, uk],
  );

  /// Документ в `items`, но вне групп — на S4.5a не виден (D60).
  static const CatalogItem outside = CatalogItem(
    id: 'req_outside_groups',
    title: 'Запрос вне групп каталога',
    hasTemplate: true,
    category: 'base_petitions',
  );

  /// Каталог S4.5a: жалоба — дубль в двух группах, [outside] — вне групп.
  /// Названия групп — как в моке Mockoon.
  static final Catalog groupedCatalog = Catalog(
    version: 'v-test',
    items: const <CatalogItem>[calc, complaint, koap, uk, outside],
    groups: [
      CatalogGroup(
        code: 'base_petitions',
        title: 'Базовый алгоритм — ходатайства',
        templateIds: [calc.id, complaint.id],
      ),
      CatalogGroup(
        code: 'base_complaints',
        title: 'Базовый алгоритм — жалобы',
        templateIds: [complaint.id],
      ),
      CatalogGroup(
        code: 'koap_5_35_1',
        title: '5.35.1 КоАП РФ',
        templateIds: [koap.id],
      ),
      CatalogGroup(code: 'uk_157', title: '157 УК РФ', templateIds: [uk.id]),
    ],
  );

  static final CatalogSections sections = CatalogSections.from(groupedCatalog);
}
