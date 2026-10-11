import 'package:alimony_core/alimony_core.dart';
import 'package:test/test.dart';

void main() {
  group('RuRegions', () {
    test('89 субъектов, коды уникальны и двузначны', () {
      final codes = RuRegions.all.map((region) => region.code);

      expect(RuRegions.all, hasLength(89));
      expect(codes.toSet(), hasLength(89));
      expect(codes, everyElement(matches(RegExp(r'^\d{2}$'))));
    });

    test('коды ФНС: Москва, Севастополь и новые субъекты', () {
      expect(RuRegions.byCode('77')?.name, 'Москва');
      expect(RuRegions.byCode('92')?.name, 'Севастополь');
      expect(RuRegions.byCode('93')?.name, 'Донецкая Народная Республика');
      expect(RuRegions.byCode('94')?.name, 'Луганская Народная Республика');
      expect(RuRegions.byCode('90')?.name, 'Запорожская область');
      expect(RuRegions.byCode('95')?.name, 'Херсонская область');
      expect(RuRegions.byCode('99'), isNull);
    });

    test('порядок — по алфавиту без «Республика» в начале', () {
      expect(RuRegions.all.take(4).map((region) => region.name), [
        'Республика Адыгея',
        'Республика Алтай',
        'Алтайский край',
        'Амурская область',
      ]);
    });

    test('пустой запрос — весь список', () {
      expect(RuRegions.search('  '), RuRegions.all);
    });

    test('поиск по подстроке названия без учёта регистра', () {
      expect(RuRegions.search('моск').map((region) => region.code), [
        '77',
        '50',
      ]);
    });

    test('поиск не различает ё и е', () {
      expect(
        RuRegions.search('кемеров').single.name,
        'Кемеровская область — Кузбасс',
      );
      expect(RuRegions.search('ЧЁРКЕССК').single.code, '09');
    });

    test('поиск по началу кода', () {
      expect(RuRegions.search('77').single.name, 'Москва');
      expect(
        RuRegions.search('7').map((region) => region.code),
        contains('70'),
      );
    });

    test('нет совпадений — пустой список', () {
      expect(RuRegions.search('Байконур'), isEmpty);
    });
  });
}
