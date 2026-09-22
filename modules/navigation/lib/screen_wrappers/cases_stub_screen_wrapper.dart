import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/routes/app_router.dart';
import 'package:navigation/stubs/cases_stub_screen.dart';

/// Враппер заглушки списка дел S2. Своего роутер-интерфейса у заглушки нет:
/// она временная и живёт в модуле навигации — переходы задаются здесь.
///
/// Гость ли человек — у гварда графа: проверка сессии одна на приложение
/// (D34), контейнер заглушка не трогает.
@RoutePage()
class CasesStubScreenWrapper extends StatelessWidget {
  const CasesStubScreenWrapper({super.key});

  @override
  Widget build(BuildContext context) => CasesStubScreen(
    hasSession: (context.router.root as AppRouter).authGuard.hasSession,
    onFillIntake: () => unawaited(context.router.push(const IntakeFlowRoute())),
    onLogin: () => unawaited(context.router.push(LoginRoute())),
  );
}
