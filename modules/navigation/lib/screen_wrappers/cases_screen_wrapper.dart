import 'package:auto_route/auto_route.dart';
import 'package:cases/cases.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/router_impls/cases_router_impl.dart';

/// Враппер списка дел S2 — корень приложения при любом числе дел (D68).
/// Без гварда: гостю S2 показывает его анкету (D51).
@RoutePage()
class CasesScreenWrapper extends StatelessWidget {
  const CasesScreenWrapper({super.key});

  @override
  Widget build(BuildContext context) =>
      const CasesScreen(router: CasesRouterImpl());
}
