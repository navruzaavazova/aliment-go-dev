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

  /// Реестр розыска ФССП — «Должник в официальном розыске?» (AG-0047, D82).
  @JsonValue('fssp_wanted_search')
  fsspWantedSearch,

  /// PDF клиента «инструкция по иску» (правило 4 «Административного иска»,
  /// К-6, AG-0047, D83): не сайт, а строка файла в шаге (`GuideFileRow`),
  /// файл — `GET /api/v1/guides/admin_claim`.
  @JsonValue('admin_claim_guide')
  adminClaimGuide,

  /// Значение, которого нет в контракте этой версии: ссылка не показывается
  /// (D15).
  unknown;

  /// Ссылка по id контракта — для мест, где id лежит строкой, а не в JSON
  /// плана: сайт инструкции в банке (`QuestionBank.blocks[].instructions[].link`,
  /// D82). Модуль банка от ядра не зависит, поэтому разбирает вызывающий.
  /// `null` — id нет; незнакомый id — [unknown], как в разборе плана.
  static StepLink? fromId(String? id) => switch (id) {
    null => null,
    'fssp_osp_search' => fsspOspSearch,
    'fssp_ip_database' => fsspIpDatabase,
    'rosim_regional' => rosimRegional,
    'torgi_gov_lots' => torgiGovLots,
    'alimony_indexation_calc' => alimonyIndexationCalc,
    'rosstat_salaries' => rosstatSalaries,
    'penalty_calc' => penaltyCalc,
    'fssp_wanted_search' => fsspWantedSearch,
    'admin_claim_guide' => adminClaimGuide,
    _ => unknown,
  };
}
