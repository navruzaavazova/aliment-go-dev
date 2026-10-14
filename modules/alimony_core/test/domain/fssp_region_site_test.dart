import 'package:alimony_core/alimony_core.dart';
import 'package:test/test.dart';

void main() {
  group('FsspRegionSite', () {
    test('адрес сайта по коду субъекта — r{код}.fssp.gov.ru (D65)', () {
      expect(FsspRegionSite.url('54'), Uri.parse('https://r54.fssp.gov.ru'));
      expect(FsspRegionSite.url('77')?.host, 'r77.fssp.gov.ru');
    });

    test('без кода — null: кнопки «Открыть сайт» нет', () {
      expect(FsspRegionSite.url(null), isNull);
    });

    test('код не из RuRegions — null: ссылку наугад не собираем', () {
      expect(FsspRegionSite.url('99'), isNull);
      expect(FsspRegionSite.url(''), isNull);
      expect(FsspRegionSite.url('77; rm'), isNull);
    });
  });
}
