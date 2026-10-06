import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/catalog_sections.dart';
import 'package:reference/reference.dart';

void main() {
  const travelBan = CatalogItem(
    id: 'pet_travel_ban',
    title: 'Ходатайство о запрете выезда',
    hasTemplate: true,
  );
  const registration = CatalogItem(
    id: 'pet_registration_ban',
    title: 'Ходатайство о запрете регистрационных действий',
    hasTemplate: true,
  );
  const search = CatalogItem(
    id: 'pet_debtor_search',
    title: 'Заявление о розыске должника',
    hasTemplate: false,
  );
  const outside = CatalogItem(
    id: 'req_outside',
    title: 'Запрос вне групп',
    hasTemplate: true,
  );

  /// Регистрационные действия — дубль в двух группах.
  final catalog = Catalog(
    version: 'v-test',
    items: const [travelBan, registration, search, outside],
    groups: [
      CatalogGroup(
        code: 'base_petitions',
        title: 'Базовый алгоритм — ходатайства',
        templateIds: const ['pet_registration_ban', 'pet_travel_ban'],
      ),
      CatalogGroup(
        code: 'search',
        title: 'Розыск',
        templateIds: const ['pet_debtor_search', 'req_unknown'],
      ),
      CatalogGroup(
        code: 'arrest',
        title: 'Арест и реализация имущества',
        templateIds: const ['pet_registration_ban'],
      ),
      CatalogGroup(
        code: 'empty',
        title: 'Группа без документов каталога',
        templateIds: const ['req_unknown'],
      ),
    ],
  );

  final sections = CatalogSections.from(catalog);

  List<String> titlesOf(List<CatalogSection> sections) =>
      sections.map((section) => section.title).toList();

  List<List<String>> idsOf(List<CatalogSection> sections) => [
    for (final section in sections) section.items.map((i) => i.id).toList(),
  ];

  group('from', () {
    test('группы и документы — в порядке клиента', () {
      expect(titlesOf(sections.sections), [
        'Базовый алгоритм — ходатайства',
        'Розыск',
        'Арест и реализация имущества',
      ]);
      expect(idsOf(sections.sections).first, [
        'pet_registration_ban',
        'pet_travel_ban',
      ]);
    });

    test('id вне items пропущен, группа без документов скрыта', () {
      expect(idsOf(sections.sections)[1], ['pet_debtor_search']);
      expect(
        titlesOf(sections.sections),
        isNot(contains('Группа без документов каталога')),
      );
    });

    test('дубль — в каждой своей группе', () {
      expect(idsOf(sections.sections).last, ['pet_registration_ban']);
    });

    test('count — уникальные документы групп, без документа вне групп', () {
      expect(sections.count, 3);
    });

    test('каталог без groups — секций нет', () {
      final old = CatalogSections.from(
        Catalog(version: 'v0', items: const [travelBan]),
      );

      expect(old.sections, isEmpty);
      expect(old.count, 0);
    });
  });

  group('filter', () {
    test('пустой запрос и пробелы — все секции, дубли во всех', () {
      expect(sections.filter(''), sections.sections);
      expect(sections.filter('   '), sections.sections);
    });

    test('подстрока без регистра, пустые секции скрыты', () {
      final found = sections.filter('РОЗЫСК');

      expect(titlesOf(found), ['Розыск']);
      expect(idsOf(found), [
        ['pet_debtor_search'],
      ]);
    });

    test('«ё» = «е» в обе стороны', () {
      final withYo = CatalogSections.from(
        Catalog(
          version: 'v-test',
          items: const [
            CatalogItem(
              id: 'a',
              title: 'Жалоба на ещё одно',
              hasTemplate: true,
            ),
          ],
          groups: [
            CatalogGroup(code: 'g', title: 'Г', templateIds: const ['a']),
          ],
        ),
      );

      expect(withYo.filter('еще'), hasLength(1));
      expect(withYo.filter('ЕЩЁ'), hasLength(1));
      expect(sections.filter('розыск').single.items, [search]);
    });

    test('дубль в результате — один раз, в первой по порядку группе', () {
      final found = sections.filter('регистрац');

      expect(titlesOf(found), ['Базовый алгоритм — ходатайства']);
      expect(idsOf(found), [
        ['pet_registration_ban'],
      ]);
    });

    test('документ вне групп не находится', () {
      expect(sections.filter('вне групп'), isEmpty);
    });

    test('ничего не нашлось — пустой список', () {
      expect(sections.filter('алименты на луну'), isEmpty);
    });
  });
}
