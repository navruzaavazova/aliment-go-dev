import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/router_impls/situation_router_impl.dart';
import 'package:situation/situation.dart';

/// Враппер S5 «Опишите ситуацию». [args] — дело из анкеты или готовое
/// дело: данные экрана, а не роутера.
@RoutePage()
class SituationScreenWrapper extends StatelessWidget {
  const SituationScreenWrapper({required this.args, super.key});

  final SituationArgs args;

  @override
  Widget build(BuildContext context) =>
      SituationScreen(args: args, router: const SituationRouterImpl());
}
