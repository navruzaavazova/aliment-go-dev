import 'package:flutter_test/flutter_test.dart';
import 'package:reference/data/dto/catalog_response.dart';
import 'package:reference/data/mapper/catalog_mapper.dart';
import 'package:reference/domain/entities/catalog.dart';

import '../../support/catalog_fixture.dart';

void main() {
  CatalogItem single(Map<String, dynamic> item) => CatalogResponse.fromJson({
    'version': 'v1',
    'items': [item],
  }).toEntity().items.single;

  group('CatalogMapper · addressee (AG-0044)', () {
    test('известное значение — в перечень', () {
      expect(
        single(catalogItemJson('claim_tds_form', 'Иск', addressee: 'court'))
            .addressee,
        CatalogAddressee.court,
      );
      expect(
        single(catalogItemJson('pet_travel_ban', 'Ходатайство')).addressee,
        CatalogAddressee.osp,
      );
    });

    test('незнакомое значение — unknown, разбор не падает', () {
      expect(
        single(
          catalogItemJson(
            'pet_travel_ban',
            'Ходатайство',
            addressee: 'bailiff',
          ),
        ).addressee,
        CatalogAddressee.unknown,
      );
    });

    test('нет поля — null: кэш до AG-0044', () {
      final json = catalogItemJson('pet_travel_ban', 'Ходатайство')
        ..remove('addressee');

      expect(single(json).addressee, isNull);
    });

    test('кэш через toJson читается обратно с тем же адресатом', () {
      final response = CatalogResponse.fromJson({
        'version': 'v1',
        'items': [
          catalogItemJson('claim_tds_form', 'Иск', addressee: 'court'),
          catalogItemJson('pet_travel_ban', 'Ходатайство', addressee: 'x'),
        ],
      });
      final cached = CatalogResponse.fromJson(response.toJson()).toEntity();

      expect(cached.items.map((item) => item.addressee), [
        CatalogAddressee.court,
        CatalogAddressee.unknown,
      ]);
    });
  });
}
