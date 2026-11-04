import 'package:json_annotation/json_annotation.dart';

/// Сайт инструкции шага (`PlanStep.links[]`, D74) — «Открыть сайт». Только id:
/// адреса зашиты в приложении, модель их не пишет.
enum StepLink {
  /// Поиск ОСП по месту жительства должника на сайте ФССП.
  @JsonValue('fssp_osp_search')
  fsspOspSearch,

  /// Банк данных исполнительных производств ФССП.
  @JsonValue('fssp_ip_database')
  fsspIpDatabase,

  /// Сайты территориальных управлений Росимущества.
  @JsonValue('rosim_regional')
  rosimRegional,

  /// Реестр лотов torgi.gov.ru.
  @JsonValue('torgi_gov_lots')
  torgiGovLots,

  /// Калькулятор индексации алиментов в твёрдой сумме.
  @JsonValue('alimony_indexation_calc')
  alimonyIndexationCalc,

  /// Таблица Росстата по среднемесячной заработной плате.
  @JsonValue('rosstat_salaries')
  rosstatSalaries,

  /// Калькулятор неустойки по алиментам.
  @JsonValue('penalty_calc')
  penaltyCalc,

  /// Значение, которого нет в контракте этой версии: ссылка не показывается
  /// (D15).
  unknown,
}
