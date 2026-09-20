import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/routes/app_router.dart';
import 'package:navigation/stubs/cases_stub_screen.dart';

/// Враппер заглушки списка дел S2. Своего роутер-интерфейса у заглушки нет:
/// она временная и живёт в модуле навигации — переход задаётся здесь.
///
/// `push`, а не `replace`: гостя с анкеты развернёт гвард на вход, и «назад»
/// должно возвращать туда, откуда пришли.
@RoutePage()
class CasesStubScreenWrapper extends StatelessWidget {
  const CasesStubScreenWrapper({super.key});

  @override
  Widget build(BuildContext context) => CasesStubScreen(
    onFillIntake: () => unawaited(context.router.push(const IntakeStubRoute())),
  );
}
