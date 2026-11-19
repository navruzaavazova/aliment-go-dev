import 'package:flutter/widgets.dart';
import 'package:ui_kit/ui_kit.dart';

/// Иконка шапки раздела спецблока по `block_id` (SPEC AG-0044 §5): задаёт
/// приложение, как адреса сайтов (D74), а не модель. Выбор «наш»; блок,
/// которого приложение не знает, — запасная `widgets`.
abstract final class PlanBlockIcons {
  static IconData of(String blockId) => switch (blockId) {
    'search' => AlgIcons.personSearch,
    'arrest_sale' => AlgIcons.lock,
    'debt_calc' => AlgIcons.calculate,
    'penalty' => AlgIcons.percent,
    'koap_5_35_1' => AlgIcons.report,
    'uk_157' => AlgIcons.localPolice,
    'punishment_control' => AlgIcons.factCheck,
    'tds_change' => AlgIcons.currencyRuble,
    'spouse_share' => AlgIcons.pieChart,
    'deal_challenge' => AlgIcons.handshake,
    'land_plot' => AlgIcons.landscape,
    'admin_claim' => AlgIcons.gavel,
    _ => AlgIcons.widgets,
  };
}
