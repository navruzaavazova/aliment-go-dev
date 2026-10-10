import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:intake/intake.dart';
import 'package:navigation/router_impls/region_picker_router_impl.dart';

/// Враппер выбора региона S4.4 (AG-0024): поверх анкеты, возвращает код
/// выбранного субъекта.
@RoutePage()
class RegionPickerScreenWrapper extends StatelessWidget {
  const RegionPickerScreenWrapper({this.currentCode, super.key});

  /// Регион в поле S4.4; `null` — не выбран.
  final String? currentCode;

  @override
  Widget build(BuildContext context) => RegionPickerScreen(
    currentCode: currentCode,
    router: const RegionPickerRouterImpl(),
  );
}
