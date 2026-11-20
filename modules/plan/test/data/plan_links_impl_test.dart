import 'package:alimony_core/alimony_core.dart';
import 'package:common_base/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:plan/data/service/plan_links_impl.dart';

class _MockLauncher extends Mock implements AppUrlLauncher {}

void main() {
  late _MockLauncher launcher;
  late PlanLinksImpl links;

  setUp(() {
    launcher = _MockLauncher();
    when(() => launcher.open(any())).thenAnswer((_) async => true);
    links = PlanLinksImpl(launcher: launcher);
  });

  group('PlanLinksImpl (D74)', () {
    const expected = <StepLink, String>{
      StepLink.fsspOspSearch: 'https://r98.fssp.gov.ru/iss/osp',
      StepLink.fsspIpDatabase: 'https://fssp.gov.ru/iss/ip',
      StepLink.rosimRegional: 'https://rosim.gov.ru',
      StepLink.torgiGovLots: 'https://torgi.gov.ru/new/public/lots/reg',
      StepLink.alimonyIndexationCalc:
          'https://timbrica.com/ru/alimony-indexation',
      StepLink.rosstatSalaries:
          'https://rosstat.gov.ru/labor_market_employment_salaries',
      StepLink.penaltyCalc:
          'https://dogovor-urist.ru/calculator/peni_alimenty/',
      StepLink.fsspWantedSearch: 'https://fssp.gov.ru/iss/ip_search',
    };

    for (final MapEntry(key: link, value: url) in expected.entries) {
      test('$link — открывает $url', () async {
        await links.open(link);

        verify(() => launcher.open(url)).called(1);
      });
    }

    test('у каждого StepLink, кроме unknown и PDF иска, есть https-адрес', () {
      for (final link in StepLink.values) {
        final url = PlanLinksImpl.urlOf(link);
        // PDF клиента — не сайт, а файл с бэкенда (D83).
        if (link == StepLink.unknown || link == StepLink.adminClaimGuide) {
          expect(url, isNull);
        } else {
          expect(Uri.parse(url!).scheme, 'https');
        }
      }
    });

    test('unknown — ничего не открывает', () async {
      await links.open(StepLink.unknown);

      verifyNever(() => launcher.open(any()));
    });
  });
}
