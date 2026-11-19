import 'package:alimony_core/alimony_core.dart';
import 'package:common_base/services.dart';
import 'package:plan/domain/services/plan_links.dart';

/// Сайты шагов спецблоков — внешним браузером через `AppUrlLauncher`.
/// Не открылось (нет браузера) — молча: показать человеку здесь нечего.
class PlanLinksImpl implements PlanLinks {
  const PlanLinksImpl({required this._launcher});

  final AppUrlLauncher _launcher;

  /// Адрес сайта [link]; `null` — у `unknown` и у PDF иска адреса нет.
  ///
  /// Адреса — из текста клиента (`rules/v2/special_blocks.md`); сайты ФССП —
  /// общие с анкетой, [FsspSites] ядра. Сайты ТУ Росимущества у клиента
  /// по регионам («https://***rosim.gov.ru») — пока общий сайт, ⏳ Q76 (4).
  static String? urlOf(StepLink link) => switch (link) {
    StepLink.fsspOspSearch => FsspSites.ospSearch,
    StepLink.fsspIpDatabase => FsspSites.ipDatabase,
    StepLink.rosimRegional => 'https://rosim.gov.ru',
    StepLink.torgiGovLots => 'https://torgi.gov.ru/new/public/lots/reg',
    StepLink.alimonyIndexationCalc =>
      'https://timbrica.com/ru/alimony-indexation',
    StepLink.rosstatSalaries =>
      'https://rosstat.gov.ru/labor_market_employment_salaries',
    StepLink.penaltyCalc =>
      'https://dogovor-urist.ru/calculator/peni_alimenty/',
    StepLink.fsspWantedSearch => FsspSites.wantedRegistry,
    // PDF клиента, а не сайт: файл с бэкенда, строка `GuideFileRow` (D83).
    StepLink.adminClaimGuide || StepLink.unknown => null,
  };

  @override
  Future<void> open(StepLink link) async {
    final url = urlOf(link);
    if (url != null) await _launcher.open(url);
  }
}
