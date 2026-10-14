import 'package:alimony_core/domain/ru_regions.dart';

/// Сайт ГУФССП региона — «Открыть сайт» у инструкции на S9 жалобы 2-го
/// уровня (D65).
///
/// Адрес — по шаблону `r{код}.fssp.gov.ru` (сайты региональных управлений
/// ФССП). Это догадка до ответа клиента (⏳ Q55): не совпадёт у части
/// регионов — правится только здесь. Бэкенд ссылку не присылает —
/// лишнее поле контракта.
abstract final class FsspRegionSite {
  static const String _host = 'fssp.gov.ru';

  /// Адрес сайта по коду субъекта (`enforcement.region`) или `null`,
  /// если кода нет или его нет в [RuRegions]: кнопки тогда нет.
  static Uri? url(String? regionCode) {
    if (regionCode == null || RuRegions.byCode(regionCode) == null) {
      return null;
    }

    return Uri.https('r$regionCode.$_host');
  }
}
