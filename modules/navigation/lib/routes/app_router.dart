import 'package:auto_route/auto_route.dart';
import 'package:navigation/screen_wrappers/start_screen_wrapper.dart';

part 'app_router.gr.dart';

/// Временный граф для проверки генерации (шаг 1 AG-0007).
@AutoRouterConfig(replaceInRouteName: 'ScreenWrapper,Route')
class AppRouter extends RootStackRouter {
  AppRouter({super.navigatorKey});

  @override
  List<AutoRoute> get routes => <AutoRoute>[
    AutoRoute(page: StartRoute.page, path: '/', initial: true),
  ];
}
