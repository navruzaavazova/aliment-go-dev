import 'package:alimony_core/domain/fssp_region_site.dart';

/// Общие сайты ФССП — «Открыть сайт» в анкете (`IntakeLinks`) и в шагах
/// плана (`PlanLinks`, D74). Один источник адресов для обеих фич: фича
/// от фичи не зависит, поэтому адреса — в ядре, рядом с [FsspRegionSite].
///
/// Адреса — из инструкции клиента
/// (`docs/client/инструкция как направлять ходатайства и жалобы.docx`)
/// и `rules/v1/special_blocks.md`; поиск отделов — из анализа AG-0034.
abstract final class FsspSites {
  /// Реестр розыска — «Должник в официальном розыске?».
  static const String wantedRegistry = 'https://fssp.gov.ru/iss/ip_search';

  /// Банк данных исполнительных производств.
  static const String ipDatabase = 'https://fssp.gov.ru/iss/ip';

  /// Поиск отдела судебных приставов по адресу.
  static const String ospSearch = 'https://r98.fssp.gov.ru/iss/osp';
}
