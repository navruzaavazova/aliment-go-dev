import 'package:auth/auth.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/router_impls/start_router_impl.dart';

/// Враппер невидимого старта — первый экран графа.
///
/// Здесь же экран получает свой роутер: роутер — код навигации, и собирать
/// его в DI значило бы завести связь, которую не видно в модуле экрана
/// и которая ломается только в рантайме.
@RoutePage()
class StartScreenWrapper extends StatelessWidget {
  const StartScreenWrapper({super.key});

  @override
  Widget build(BuildContext context) =>
      const StartScreen(router: StartRouterImpl());
}
